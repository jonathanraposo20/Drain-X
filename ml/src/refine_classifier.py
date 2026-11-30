"""Phase 5.5 Classifier Refinement & Threshold Tuning (Train & Validation ONLY)."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any, Dict, List, Tuple

import joblib
import numpy as np
import pandas as pd
import yaml
from sklearn.ensemble import (
    ExtraTreesClassifier,
    HistGradientBoostingClassifier,
    RandomForestClassifier,
)
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (
    average_precision_score,
    brier_score_loss,
    confusion_matrix,
    f1_score,
    fbeta_score,
    precision_score,
    recall_score,
    roc_auc_score,
)

from ml.src.model_comparison import build_model_pipeline, load_feature_schema
from ml.src.temporal_persistence import apply_temporal_persistence
from ml.src.validation_early_warning import evaluate_early_warning


def load_train_val_classification(cfg: Dict[str, Any]) -> Tuple[pd.DataFrame, pd.DataFrame, List[str]]:
    """Load ONLY train and validation classification datasets (test remains locked)."""
    feat_cols, id_cols, tgt_cols = load_feature_schema(
        cfg["paths"]["feature_config"],
        cfg["paths"]["feature_dictionary"],
    )
    tr = pd.read_csv(cfg["paths"]["train_classification"])
    va = pd.read_csv(cfg["paths"]["val_classification"])
    if set(tr["event_id"].unique()) & set(va["event_id"].unique()):
        raise AssertionError("Event overlap detected between train and validation!")
    expected = set(id_cols + feat_cols + tgt_cols)
    for name, df in [("train", tr), ("validation", va)]:
        missing = expected - set(df.columns)
        if missing:
            raise ValueError(f"classification/{name} missing columns: {sorted(missing)}")
    return tr, va, feat_cols


def compute_row_metrics(y_true: np.ndarray, y_prob: np.ndarray, threshold: float) -> Dict[str, Any]:
    y_pred = (y_prob >= threshold).astype(int)
    tn, fp, fn, tp = confusion_matrix(y_true, y_pred, labels=[0, 1]).ravel()
    return {
        "threshold": float(threshold),
        "tp": int(tp),
        "fp": int(fp),
        "tn": int(tn),
        "fn": int(fn),
        "precision": float(precision_score(y_true, y_pred, zero_division=0)),
        "recall": float(recall_score(y_true, y_pred, zero_division=0)),
        "f1": float(f1_score(y_true, y_pred, zero_division=0)),
        "f2": float(fbeta_score(y_true, y_pred, beta=2.0, zero_division=0)),
        "fpr": float(fp / (fp + tn)) if (fp + tn) > 0 else np.nan,
        "fnr": float(fn / (fn + tp)) if (fn + tp) > 0 else np.nan,
        "pr_auc": float(average_precision_score(y_true, y_prob)),
        "roc_auc": float(roc_auc_score(y_true, y_prob)),
        "brier_score": float(brier_score_loss(y_true, y_prob)),
    }


def run_classifier_refinement(config_path: str | Path = "ml/configs/phase_5_5_config.yaml") -> Dict[str, Any]:
    """Train/evaluate candidate classifiers and sweep thresholds on validation ONLY."""
    with open(config_path, "r", encoding="utf-8") as f:
        cfg = yaml.safe_load(f)

    seed = int(cfg["random_seed"])
    horizon = float(cfg["prediction_horizon_minutes"])
    thresholds = [float(t) for t in cfg["classification"]["thresholds"]]
    cand_dir = Path(cfg["paths"]["candidates_dir"])
    eval_dir = Path(cfg["paths"]["eval_output_dir"])
    cand_dir.mkdir(parents=True, exist_ok=True)
    eval_dir.mkdir(parents=True, exist_ok=True)

    tr, va, feat_cols = load_train_val_classification(cfg)
    X_tr, y_tr = tr[feat_cols], tr["will_cross_within_120min"].to_numpy(dtype=int)
    X_va, y_va = va[feat_cols], va["will_cross_within_120min"].to_numpy(dtype=int)

    # Load original Phase 4 selected classifier (read-only)
    orig_cls = joblib.load(Path(cfg["paths"]["original_selected_dir"]) / "classifier.joblib")

    candidates: List[Tuple[str, Any, bool, bool]] = [
        ("orig_rf_d10_l5", orig_cls, False, True),  # (name, estimator_or_pipe, scale, is_pretrained)
        ("rf_d8_l10", RandomForestClassifier(n_estimators=300, max_depth=8, min_samples_leaf=10, random_state=seed, n_jobs=-1), False, False),
        ("rf_d12_l5", RandomForestClassifier(n_estimators=400, max_depth=12, min_samples_leaf=5, max_features="sqrt", random_state=seed, n_jobs=-1), False, False),
        ("rf_d10_l15_bal_sub", RandomForestClassifier(n_estimators=300, max_depth=10, min_samples_leaf=15, class_weight="balanced_subsample", random_state=seed, n_jobs=-1), False, False),
        ("extra_trees_d10_l10", ExtraTreesClassifier(n_estimators=300, max_depth=10, min_samples_leaf=10, random_state=seed, n_jobs=-1), False, False),
        ("hist_gb_lr003_l31", HistGradientBoostingClassifier(learning_rate=0.03, max_leaf_nodes=31, min_samples_leaf=30, l2_regularization=1.0, random_state=seed), False, False),
        ("hist_gb_lr005_l15", HistGradientBoostingClassifier(learning_rate=0.05, max_leaf_nodes=15, min_samples_leaf=50, l2_regularization=5.0, random_state=seed), False, False),
        ("logreg_c01", LogisticRegression(C=0.1, max_iter=1000, random_state=seed), True, False),
    ]

    cls_rows: List[Dict[str, Any]] = []
    thr_rows: List[Dict[str, Any]] = []
    val_probs: Dict[str, np.ndarray] = {}

    for name, est, scale, pretrained in candidates:
        if pretrained:
            pipe = est
        else:
            pipe = build_model_pipeline(est, scale_features=scale)
            pipe.fit(X_tr, y_tr)
            joblib.dump(pipe, cand_dir / f"cls_{name}.joblib")

        p_va = pipe.predict_proba(X_va)[:, 1]
        val_probs[name] = p_va

        # Evaluate across all thresholds
        va_eval = va[["event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes"]].copy()
        va_eval["prob_cross"] = p_va

        best_score = -1.0
        best_thr = 0.15
        for thr in thresholds:
            rm = compute_row_metrics(y_va, p_va, thr)
            va_eval["pred_warn"] = apply_temporal_persistence(va_eval, "prob_cross", thr, min_consecutive=1)
            ew, _ = evaluate_early_warning(va_eval, "pred_warn", horizon_minutes=horizon)
            row = {
                "model_name": name,
                **rm,
                "event_node_detection_rate": ew["event_node_detection_rate"],
                "n_detected_series": ew["n_detected_series"],
                "n_crossing_series": ew["n_crossing_series"],
                "useful_15m_rate": ew["useful_15m_rate"],
                "useful_30m_rate": ew["useful_30m_rate"],
                "useful_60m_rate": ew["useful_60m_rate"],
                "useful_90m_rate": ew["useful_90m_rate"],
                "lead_time_median_min": ew["lead_time_median_min"],
                "n_false_alarm_series": ew["n_false_alarm_series"],
                "false_alarm_series_rate": ew["false_alarm_series_rate"],
            }
            thr_rows.append(row)

            # Balanced criterion: F2-score + useful_30m_rate - 0.5*false_alarm_series_rate
            composite = rm["f2"] + 0.35 * ew["useful_30m_rate"] - 0.25 * ew["false_alarm_series_rate"]
            if composite > best_score:
                best_score = composite
                best_thr = thr

        # Record summary at thr=0.15 and at best_thr
        for tag, thr_use in [("thr_0.15", 0.15), ("val_best_composite", best_thr)]:
            rm = compute_row_metrics(y_va, p_va, thr_use)
            va_eval["pred_warn"] = apply_temporal_persistence(va_eval, "prob_cross", thr_use, min_consecutive=1)
            ew, _ = evaluate_early_warning(va_eval, "pred_warn", horizon_minutes=horizon)
            cls_rows.append({
                "model_name": name,
                "eval_mode": tag,
                **rm,
                "event_node_detection_rate": ew["event_node_detection_rate"],
                "useful_30m_rate": ew["useful_30m_rate"],
                "false_alarm_series_rate": ew["false_alarm_series_rate"],
                "n_false_alarm_series": ew["n_false_alarm_series"],
                "lead_time_median_min": ew["lead_time_median_min"],
            })

    cls_df = pd.DataFrame(cls_rows).sort_values(["eval_mode", "pr_auc"], ascending=[True, False])
    thr_df = pd.DataFrame(thr_rows)
    cls_df.to_csv(eval_dir / "classifier_refinement.csv", index=False)
    thr_df.to_csv(eval_dir / "threshold_comparison.csv", index=False)
    return {"cls_df": cls_df, "thr_df": thr_df, "val_probs": val_probs}
