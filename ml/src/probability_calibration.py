"""Leakage-safe event-grouped probability calibration for Phase 5.5."""

from __future__ import annotations

from typing import Any, Dict, List, Tuple

import joblib
import numpy as np
import pandas as pd
from sklearn.base import clone
from sklearn.calibration import CalibratedClassifierCV
from sklearn.metrics import average_precision_score, brier_score_loss, log_loss, roc_auc_score
from sklearn.model_selection import GroupKFold


def compute_ece(y_true: np.ndarray, y_prob: np.ndarray, n_bins: int = 10) -> Tuple[float, pd.DataFrame]:
    """Compute 10-bin uniform Expected Calibration Error (ECE) on [0, 1]."""
    bins = np.linspace(0.0, 1.0, n_bins + 1)
    rows: List[Dict[str, Any]] = []
    ece = 0.0
    n = len(y_true)
    for i in range(n_bins):
        lo, hi = bins[i], bins[i + 1]
        mask = (y_prob >= lo) & (y_prob <= hi) if i == n_bins - 1 else (y_prob >= lo) & (y_prob < hi)
        cnt = int(mask.sum())
        if cnt > 0:
            mp = float(y_prob[mask].mean())
            op = float(y_true[mask].mean())
            gap = abs(op - mp)
            ece += (cnt / n) * gap
            pos = int(y_true[mask].sum())
        else:
            mp, op, gap, pos = np.nan, np.nan, np.nan, 0
        rows.append({
            "bin_range": f"[{lo:.2f}, {hi:.2f}{']' if i == n_bins - 1 else ')'}",
            "n_samples": cnt,
            "n_positives": pos,
            "mean_predicted_prob": mp,
            "observed_positive_rate": op,
            "abs_gap": gap,
        })
    return float(ece), pd.DataFrame(rows)


def evaluate_calibration_methods(
    base_pipeline: Any,
    X_tr: pd.DataFrame,
    y_tr: np.ndarray,
    groups_tr: np.ndarray,
    X_va: pd.DataFrame,
    y_va: np.ndarray,
    n_splits: int = 5,
) -> Tuple[pd.DataFrame, Dict[str, Any], Dict[str, pd.DataFrame]]:
    """Compare uncalibrated, event-grouped sigmoid, and event-grouped isotonic calibration.

    All calibrators are fitted strictly on training data using GroupKFold(groups=event_id),
    and evaluated on the untouched validation partition (zero validation or test leakage).
    """
    gkf = list(GroupKFold(n_splits=n_splits).split(X_tr, y_tr, groups=groups_tr))

    results: List[Dict[str, Any]] = []
    calibrators: Dict[str, Any] = {}
    bin_tables: Dict[str, pd.DataFrame] = {}

    # 1. Uncalibrated baseline
    p_uncal = base_pipeline.predict_proba(X_va)[:, 1]
    ece_u, bins_u = compute_ece(y_va, p_uncal, n_bins=10)
    results.append({
        "method": "uncalibrated",
        "brier_score": float(brier_score_loss(y_va, p_uncal)),
        "log_loss": float(log_loss(y_va, np.clip(p_uncal, 1e-7, 1 - 1e-7))),
        "ece_10bin": ece_u,
        "pr_auc": float(average_precision_score(y_va, p_uncal)),
        "roc_auc": float(roc_auc_score(y_va, p_uncal)),
        "prob_max": float(p_uncal.max()),
    })
    calibrators["uncalibrated"] = base_pipeline
    bin_tables["uncalibrated"] = bins_u

    # 2. Sigmoid & Isotonic via event-grouped CV on train only
    for method in ["sigmoid", "isotonic"]:
        cal = CalibratedClassifierCV(estimator=clone(base_pipeline), method=method, cv=gkf)
        cal.fit(X_tr, y_tr)
        p_cal = cal.predict_proba(X_va)[:, 1]
        ece_c, bins_c = compute_ece(y_va, p_cal, n_bins=10)
        results.append({
            "method": method,
            "brier_score": float(brier_score_loss(y_va, p_cal)),
            "log_loss": float(log_loss(y_va, np.clip(p_cal, 1e-7, 1 - 1e-7))),
            "ece_10bin": ece_c,
            "pr_auc": float(average_precision_score(y_va, p_cal)),
            "roc_auc": float(roc_auc_score(y_va, p_cal)),
            "prob_max": float(p_cal.max()),
        })
        calibrators[method] = cal
        bin_tables[method] = bins_c

    return pd.DataFrame(results), calibrators, bin_tables
