"""Train, tune, and select classification models for will_cross_within_120min (Phase 4)."""

from __future__ import annotations

import itertools
import json
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Tuple

import numpy as np
import pandas as pd
from sklearn.dummy import DummyClassifier
from sklearn.ensemble import HistGradientBoostingClassifier, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import average_precision_score

from ml.src.model_comparison import (
    build_model_pipeline,
    compute_classification_metrics,
    load_partition_datasets,
    load_training_config,
    save_model_artifact,
)


def _sweep_thresholds(
    y_true: np.ndarray,
    y_prob: np.ndarray,
    thresholds: List[float],
) -> pd.DataFrame:
    """Evaluate classification metrics across candidate probability thresholds."""
    rows = []
    for thr in thresholds:
        y_pred = (y_prob >= thr).astype(int)
        m = compute_classification_metrics(y_true, y_prob, y_pred)
        m["threshold"] = float(thr)
        rows.append(m)
    return pd.DataFrame(rows)


def _select_threshold(sweep_df: pd.DataFrame) -> Tuple[float, str]:
    """Select decision threshold on validation data balancing recall and false warnings.

    Uses F2-score (weighting recall 2x precision) among thresholds that achieve
    precision >= 0.30 (if any), falling back to overall max F2-score.
    """
    viable = sweep_df[sweep_df["precision"] >= 0.30]
    if viable.empty:
        best_row = sweep_df.loc[sweep_df["f2"].idxmax()]
        rationale = "Maximized validation F2-score (fallback: no threshold reached precision >= 0.30)"
    else:
        best_row = viable.loc[viable["f2"].idxmax()]
        rationale = (
            f"Maximized validation F2-score ({best_row['f2']:.4f}) subject to precision >= 0.30 "
            f"(recall={best_row['recall']:.4f}, precision={best_row['precision']:.4f})"
        )
    return float(best_row["threshold"]), rationale


def _tune_model_family(
    family_name: str,
    estimator_fn: Any,
    param_grid: Dict[str, List[Any]],
    scale_features: bool,
    X_train: pd.DataFrame,
    y_train: np.ndarray,
    X_val: pd.DataFrame,
    y_val: np.ndarray,
) -> Tuple[Any, Dict[str, Any], float]:
    """Run controlled grid search on validation PR-AUC for one model family."""
    keys = list(param_grid.keys())
    combos = list(itertools.product(*(param_grid[k] for k in keys))) if keys else [()]

    best_pipe = None
    best_params: Dict[str, Any] = {}
    best_pr_auc = -1.0

    for vals in combos:
        params = dict(zip(keys, vals))
        est = estimator_fn(params)
        pipe = build_model_pipeline(est, scale_features=scale_features)
        pipe.fit(X_train, y_train)
        y_prob = pipe.predict_proba(X_val)[:, 1]
        pr_auc = float(average_precision_score(y_val, y_prob))
        if pr_auc > best_pr_auc:
            best_pr_auc = pr_auc
            best_pipe = pipe
            best_params = params

    assert best_pipe is not None
    print(f"  [{family_name}] best val PR-AUC={best_pr_auc:.4f} params={best_params}")
    return best_pipe, best_params, best_pr_auc


def train_all_classifiers(config_path: str | Path = "ml/configs/training_config.yaml") -> Dict[str, Any]:
    """Train all candidate classifiers, tune on validation, and persist selected model."""
    cfg = load_training_config(config_path)
    seed = int(cfg["random_seed"])
    target_col = cfg["classification"]["target_column"]
    thresholds = [float(t) for t in cfg["classification"]["thresholds_grid"]]
    grids = cfg["classification"]["hyperparameter_grids"]

    tr_df, va_df, _te_df, feat_cols = load_partition_datasets(cfg, task="classification")
    X_train, y_train = tr_df[feat_cols], tr_df[target_col].to_numpy(dtype=int)
    X_val, y_val = va_df[feat_cols], va_df[target_col].to_numpy(dtype=int)

    candidates_spec = [
        ("dummy_prior", lambda _p: DummyClassifier(strategy="prior"), {}, False),
        (
            "logistic_regression_default",
            lambda p: LogisticRegression(max_iter=2000, random_state=seed, **p),
            grids["logistic_regression"],
            True,
        ),
        (
            "logistic_regression_balanced",
            lambda p: LogisticRegression(max_iter=2000, class_weight="balanced", random_state=seed, **p),
            grids["logistic_regression"],
            True,
        ),
        (
            "random_forest_default",
            lambda p: RandomForestClassifier(random_state=seed, n_jobs=-1, **p),
            grids["random_forest"],
            False,
        ),
        (
            "random_forest_balanced",
            lambda p: RandomForestClassifier(class_weight="balanced_subsample", random_state=seed, n_jobs=-1, **p),
            grids["random_forest"],
            False,
        ),
        (
            "hist_gb_default",
            lambda p: HistGradientBoostingClassifier(random_state=seed, **p),
            grids["hist_gradient_boosting"],
            False,
        ),
        (
            "hist_gb_balanced",
            lambda p: HistGradientBoostingClassifier(class_weight="balanced", random_state=seed, **p),
            grids["hist_gradient_boosting"],
            False,
        ),
    ]

    cand_dir = Path(cfg["paths"]["candidate_models_dir"])
    eval_dir = Path(cfg["paths"]["eval_output_dir"])
    eval_dir.mkdir(parents=True, exist_ok=True)

    summary_rows: List[Dict[str, Any]] = []
    sweep_rows: List[pd.DataFrame] = []
    fitted_candidates: Dict[str, Tuple[Any, Dict[str, Any]]] = {}

    print("Training candidate classifiers (validation-only tuning)...")
    for name, fn, grid, scale in candidates_spec:
        pipe, best_params, _ = _tune_model_family(
            name, fn, grid, scale, X_train, y_train, X_val, y_val
        )
        y_prob_val = pipe.predict_proba(X_val)[:, 1]
        if name == "dummy_prior":
            sel_thr, rationale = 0.5, "Baseline prior classifier (default 0.50 threshold)"
        else:
            sweep_df = _sweep_thresholds(y_val, y_prob_val, thresholds)
            sweep_df["model_name"] = name
            sweep_rows.append(sweep_df)
            sel_thr, rationale = _select_threshold(sweep_df)

        y_pred_default = (y_prob_val >= 0.50).astype(int)
        y_pred_tuned = (y_prob_val >= sel_thr).astype(int)
        m_def = compute_classification_metrics(y_val, y_prob_val, y_pred_default)
        m_tun = compute_classification_metrics(y_val, y_prob_val, y_pred_tuned)

        meta = {
            "model_name": name,
            "task": "classification",
            "version": cfg["model_version"],
            "feature_schema": feat_cols,
            "num_features": len(feat_cols),
            "target_column": target_col,
            "selected_threshold": sel_thr,
            "threshold_rationale": rationale,
            "best_params": best_params,
            "scale_features": scale,
            "train_samples": int(len(X_train)),
            "train_positives": int(np.sum(y_train == 1)),
            "validation_metrics_default_050": m_def,
            "validation_metrics_tuned": m_tun,
            "training_timestamp_utc": datetime.now(timezone.utc).isoformat(),
            "random_seed": seed,
        }
        save_model_artifact(
            pipe,
            cand_dir / f"cls_{name}.joblib",
            cand_dir / f"cls_{name}_metadata.json",
            meta,
        )
        fitted_candidates[name] = (pipe, meta)
        summary_rows.append({"model_name": name, "threshold": sel_thr, **m_tun})

    if sweep_rows:
        pd.concat(sweep_rows, ignore_index=True).to_csv(
            eval_dir / "classification_threshold_sweep_val.csv", index=False
        )

    # Select best model on validation PR-AUC (excluding dummy)
    non_dummy = [r for r in summary_rows if r["model_name"] != "dummy_prior"]
    best_row = max(non_dummy, key=lambda r: r["pr_auc"])
    best_name = str(best_row["model_name"])
    best_pipe, best_meta = fitted_candidates[best_name]

    sel_dir = Path(cfg["paths"]["selected_models_dir"])
    save_model_artifact(
        best_pipe,
        sel_dir / "classifier.joblib",
        sel_dir / "classifier_metadata.json",
        best_meta,
    )
    print(f"Selected classifier: {best_name} (val PR-AUC={best_row['pr_auc']:.4f}, thr={best_row['threshold']})")
    return {"selected_model": best_name, "validation_summary": summary_rows}


if __name__ == "__main__":
    result = train_all_classifiers()
    print(json.dumps(result["selected_model"]))
