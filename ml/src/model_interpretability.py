"""Phase 4 model interpretability: model-native importances and validation permutation importance."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any, Dict, List

import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.inspection import permutation_importance
from sklearn.metrics import average_precision_score, make_scorer, mean_absolute_error

from ml.src.model_comparison import (
    clip_ttf_predictions,
    load_partition_datasets,
    load_training_config,
)


def _extract_native_importance(pipeline: Any, feature_names: List[str]) -> np.ndarray:
    model = pipeline.named_steps["model"]
    if hasattr(model, "feature_importances_"):
        return np.asarray(model.feature_importances_, dtype=float)
    if hasattr(model, "coef_"):
        coef = np.asarray(model.coef_, dtype=float).ravel()
        return np.abs(coef)
    return np.full(len(feature_names), np.nan, dtype=float)


def run_interpretability(config_path: str | Path = "ml/configs/training_config.yaml") -> pd.DataFrame:
    """Compute native and validation permutation importances for selected classifier and regressor."""
    cfg = load_training_config(config_path)
    seed = int(cfg["random_seed"])
    sel_dir = Path(cfg["paths"]["selected_models_dir"])
    eval_dir = Path(cfg["paths"]["eval_output_dir"])
    plots_dir = Path(cfg["paths"]["plots_dir"])
    eval_dir.mkdir(parents=True, exist_ok=True)
    plots_dir.mkdir(parents=True, exist_ok=True)

    clip_min = float(cfg["ttf_clip_min_minutes"])
    clip_max = float(cfg["ttf_clip_max_minutes"])

    _tr_c, va_cls, _te_c, feat_cols = load_partition_datasets(cfg, "classification")
    _tr_r, va_reg, _te_r, _ = load_partition_datasets(cfg, "regression")

    sel_cls = joblib.load(sel_dir / "classifier.joblib")
    with open(sel_dir / "classifier_metadata.json", "r", encoding="utf-8") as f:
        cls_meta = json.load(f)
    sel_reg = joblib.load(sel_dir / "regressor.joblib")
    with open(sel_dir / "regressor_metadata.json", "r", encoding="utf-8") as f:
        reg_meta = json.load(f)

    # 1. Classifier Permutation Importance on Validation (PR-AUC)
    X_val_c = va_cls[feat_cols]
    y_val_c = va_cls["will_cross_within_120min"].to_numpy(dtype=int)
    pr_scorer = make_scorer(average_precision_score, response_method="predict_proba")
    perm_c = permutation_importance(
        sel_cls,
        X_val_c,
        y_val_c,
        scoring=pr_scorer,
        n_repeats=5,
        random_state=seed,
        n_jobs=-1,
    )
    nat_c = _extract_native_importance(sel_cls, feat_cols)

    # 2. Regressor Permutation Importance on Validation (clipped MAE)
    X_val_r = va_reg[feat_cols]
    y_val_r = va_reg["ttf_minutes"].to_numpy(dtype=float)

    def _clipped_neg_mae(y_true: np.ndarray, y_pred: np.ndarray) -> float:
        return -float(mean_absolute_error(y_true, clip_ttf_predictions(y_pred, clip_min, clip_max)))

    mae_scorer = make_scorer(_clipped_neg_mae)
    perm_r = permutation_importance(
        sel_reg,
        X_val_r,
        y_val_r,
        scoring=mae_scorer,
        n_repeats=10,
        random_state=seed,
        n_jobs=-1,
    )
    nat_r = _extract_native_importance(sel_reg, feat_cols)

    rows: List[Dict[str, Any]] = []
    for i, feat in enumerate(feat_cols):
        rows.append(
            {
                "task": "classification",
                "model_name": cls_meta["model_name"],
                "feature": feat,
                "native_importance": float(nat_c[i]) if np.isfinite(nat_c[i]) else np.nan,
                "perm_importance_mean": float(perm_c.importances_mean[i]),
                "perm_importance_std": float(perm_c.importances_std[i]),
                "scoring_metric": "pr_auc_drop",
            }
        )
        rows.append(
            {
                "task": "regression",
                "model_name": reg_meta["model_name"],
                "feature": feat,
                "native_importance": float(nat_r[i]) if np.isfinite(nat_r[i]) else np.nan,
                "perm_importance_mean": float(perm_r.importances_mean[i]),
                "perm_importance_std": float(perm_r.importances_std[i]),
                "scoring_metric": "mae_increase_min",
            }
        )

    imp_df = pd.DataFrame(rows)
    imp_df.to_csv(eval_dir / "feature_importance.csv", index=False)

    # Plots
    for task, fname, title, xlabel in [
        (
            "classification",
            "08_feature_importance_classifier.png",
            f"Top 15 Features — {cls_meta['model_name']} (Validation Permutation PR-AUC)",
            "Mean PR-AUC Drop on Permutation",
        ),
        (
            "regression",
            "09_feature_importance_regressor.png",
            f"Top 15 Features — {reg_meta['model_name']} (Validation Permutation MAE)",
            "Mean MAE Increase (min) on Permutation",
        ),
    ]:
        sub = imp_df[imp_df["task"] == task].sort_values("perm_importance_mean", ascending=False).head(15)
        sub = sub.iloc[::-1]
        fig, ax = plt.subplots(figsize=(8.5, 5.5))
        ax.barh(sub["feature"], sub["perm_importance_mean"], xerr=sub["perm_importance_std"], color="#2b6cb0", alpha=0.9)
        ax.set_xlabel(xlabel)
        ax.set_title(title)
        ax.grid(axis="x", alpha=0.3)
        fig.tight_layout()
        fig.savefig(plots_dir / fname, dpi=150)
        plt.close(fig)

    print("Saved feature_importance.csv and interpretability plots.")
    return imp_df


if __name__ == "__main__":
    df = run_interpretability()
    print(df.sort_values(["task", "perm_importance_mean"], ascending=[True, False]).groupby("task").head(5))
