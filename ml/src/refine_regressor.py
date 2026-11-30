"""Phase 5.5 Regression Refinement & TTF-Range Bias Analysis (Train & Validation ONLY)."""

from __future__ import annotations

from pathlib import Path
from typing import Any, Dict, List, Tuple

import joblib
import numpy as np
import pandas as pd
import yaml
from sklearn.compose import TransformedTargetRegressor
from sklearn.ensemble import HistGradientBoostingRegressor, RandomForestRegressor
from sklearn.linear_model import Ridge
from sklearn.metrics import mean_absolute_error, median_absolute_error, r2_score, root_mean_squared_error

from ml.src.model_comparison import build_model_pipeline, clip_ttf_predictions, load_feature_schema


def load_train_val_regression(cfg: Dict[str, Any]) -> Tuple[pd.DataFrame, pd.DataFrame, List[str]]:
    """Load ONLY train and validation regression datasets (test remains locked)."""
    feat_cols, id_cols, tgt_cols = load_feature_schema(
        cfg["paths"]["feature_config"],
        cfg["paths"]["feature_dictionary"],
    )
    tr = pd.read_csv(cfg["paths"]["train_regression"])
    va = pd.read_csv(cfg["paths"]["val_regression"])
    if set(tr["event_id"].unique()) & set(va["event_id"].unique()):
        raise AssertionError("Event overlap detected between train and validation!")
    expected = set(id_cols + feat_cols + tgt_cols)
    for name, df in [("train", tr), ("validation", va)]:
        missing = expected - set(df.columns)
        if missing:
            raise ValueError(f"regression/{name} missing columns: {sorted(missing)}")
    return tr, va, feat_cols


def compute_reg_metrics(y_true: np.ndarray, y_pred: np.ndarray) -> Dict[str, Any]:
    err = y_pred - y_true
    return {
        "n_samples": int(len(y_true)),
        "mae_minutes": float(mean_absolute_error(y_true, y_pred)),
        "rmse_minutes": float(root_mean_squared_error(y_true, y_pred)),
        "median_ae_minutes": float(median_absolute_error(y_true, y_pred)),
        "r2": float(r2_score(y_true, y_pred)) if len(y_true) > 1 else np.nan,
        "bias_mean_error_min": float(np.mean(err)),
    }


def _ttf_log_fwd(y: np.ndarray) -> np.ndarray:
    return np.log1p(np.maximum(y - 5.0, 0.0))


def _ttf_log_inv(z: np.ndarray) -> np.ndarray:
    return np.expm1(z) + 5.0


def _ttf_bucket(ttf: float) -> str:
    if ttf <= 30.0:
        return "5-30 min"
    if ttf <= 60.0:
        return "30-60 min"
    if ttf <= 90.0:
        return "60-90 min"
    return "90-120 min"


def run_regressor_refinement(config_path: str | Path = "ml/configs/phase_5_5_config.yaml") -> Dict[str, Any]:
    """Train and evaluate candidate regressors on train/validation ONLY."""
    with open(config_path, "r", encoding="utf-8") as f:
        cfg = yaml.safe_load(f)

    seed = int(cfg["random_seed"])
    clip_min = float(cfg["ttf_clip_min_minutes"])
    clip_max = float(cfg["ttf_clip_max_minutes"])
    cand_dir = Path(cfg["paths"]["candidates_dir"])
    eval_dir = Path(cfg["paths"]["eval_output_dir"])
    cand_dir.mkdir(parents=True, exist_ok=True)
    eval_dir.mkdir(parents=True, exist_ok=True)

    tr, va, feat_cols = load_train_val_regression(cfg)
    X_tr, y_tr = tr[feat_cols], tr["ttf_minutes"].to_numpy(dtype=float)
    X_va, y_va = va[feat_cols], va["ttf_minutes"].to_numpy(dtype=float)

    orig_reg = joblib.load(Path(cfg["paths"]["original_selected_dir"]) / "regressor.joblib")

    candidates: List[Tuple[str, Any, bool, bool]] = [
        ("orig_hist_gb", orig_reg, False, True),
        ("hist_gb_l1_loss", HistGradientBoostingRegressor(loss="absolute_error", learning_rate=0.03, max_leaf_nodes=15, min_samples_leaf=15, l2_regularization=1.0, random_state=seed), False, False),
        ("hist_gb_lr005_l31", HistGradientBoostingRegressor(loss="squared_error", learning_rate=0.05, max_leaf_nodes=31, min_samples_leaf=20, l2_regularization=1.0, random_state=seed), False, False),
        ("hist_gb_log1p_target", TransformedTargetRegressor(
            regressor=HistGradientBoostingRegressor(learning_rate=0.03, max_leaf_nodes=15, min_samples_leaf=10, random_state=seed),
            func=_ttf_log_fwd,
            inverse_func=_ttf_log_inv,
        ), False, False),
        ("rf_reg_d10_l5", RandomForestRegressor(n_estimators=300, max_depth=10, min_samples_leaf=5, random_state=seed, n_jobs=-1), False, False),
        ("rf_reg_d14_l3", RandomForestRegressor(n_estimators=300, max_depth=14, min_samples_leaf=3, random_state=seed, n_jobs=-1), False, False),
        ("ridge_alpha10", Ridge(alpha=10.0), True, False),
    ]

    rows: List[Dict[str, Any]] = []
    val_preds: Dict[str, np.ndarray] = {}

    for name, est, scale, pretrained in candidates:
        if pretrained:
            pipe = est
        else:
            pipe = build_model_pipeline(est, scale_features=scale)
            pipe.fit(X_tr, y_tr)
            joblib.dump(pipe, cand_dir / f"reg_{name}.joblib")

        pred_va = clip_ttf_predictions(pipe.predict(X_va), clip_min, clip_max)
        val_preds[name] = pred_va
        m_all = compute_reg_metrics(y_va, pred_va)

        # TTF range breakdown
        va_tmp = va[["node_id", "event_id", "ttf_minutes"]].copy()
        va_tmp["pred"] = pred_va
        va_tmp["bucket"] = va_tmp["ttf_minutes"].apply(_ttf_bucket)

        range_biases = {}
        for b in ["5-30 min", "30-60 min", "60-90 min", "90-120 min"]:
            gb = va_tmp[va_tmp["bucket"] == b]
            mb = compute_reg_metrics(gb["ttf_minutes"].to_numpy(float), gb["pred"].to_numpy(float))
            range_biases[f"mae_{b.replace(' ', '_')}"] = mb["mae_minutes"]
            range_biases[f"bias_{b.replace(' ', '_')}"] = mb["bias_mean_error_min"]

        rows.append({
            "model_name": name,
            **m_all,
            **range_biases,
        })

    reg_df = pd.DataFrame(rows).sort_values("mae_minutes")
    reg_df.to_csv(eval_dir / "regressor_refinement.csv", index=False)
    return {"reg_df": reg_df, "val_preds": val_preds}
