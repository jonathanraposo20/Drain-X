"""Phase 6 — One-Time Final Locked Test Evaluation of Frozen Phase 5.5 Configuration.

Strictly evaluation-only. Does not tune, retrain, recalibrate, or modify any model or dataset.
"""

from __future__ import annotations

import hashlib
import json
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Tuple

import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from sklearn.metrics import (
    ConfusionMatrixDisplay,
    PrecisionRecallDisplay,
    RocCurveDisplay,
    accuracy_score,
    average_precision_score,
    brier_score_loss,
    confusion_matrix,
    f1_score,
    mean_absolute_error,
    median_absolute_error,
    precision_score,
    r2_score,
    recall_score,
    roc_auc_score,
    root_mean_squared_error,
)

from ml.src.model_comparison import clip_ttf_predictions
from ml.src.probability_calibration import compute_ece
from ml.src.temporal_persistence import apply_temporal_persistence
from ml.src.validation_early_warning import evaluate_early_warning


ROOT = Path("c:/Drain-X")
OUT_DIR = ROOT / "evaluation" / "phase_6"
PLOTS_DIR = OUT_DIR / "plots"


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def _ttf_bucket(ttf: float) -> str:
    if ttf <= 30.0:
        return "5-30 min"
    if ttf <= 60.0:
        return "30-60 min"
    if ttf <= 90.0:
        return "60-90 min"
    return "90-120 min"


def compute_cls_full(y_true: np.ndarray, y_prob: np.ndarray, thr: float) -> Dict[str, Any]:
    y_pred = (y_prob >= thr).astype(int)
    tn, fp, fn, tp = confusion_matrix(y_true, y_pred, labels=[0, 1]).ravel()
    spec = float(tn / (tn + fp)) if (tn + fp) > 0 else np.nan
    fpr = float(fp / (fp + tn)) if (fp + tn) > 0 else np.nan
    fnr = float(fn / (fn + tp)) if (fn + tp) > 0 else np.nan
    ece, cal_bins = compute_ece(y_true, y_prob, n_bins=10)
    return {
        "metrics": {
            "threshold": float(thr),
            "n_samples": int(len(y_true)),
            "n_positives": int(y_true.sum()),
            "n_negatives": int((1 - y_true).sum()),
            "tp": int(tp),
            "fp": int(fp),
            "tn": int(tn),
            "fn": int(fn),
            "accuracy": float(accuracy_score(y_true, y_pred)),
            "precision": float(precision_score(y_true, y_pred, zero_division=0)),
            "recall": float(recall_score(y_true, y_pred, zero_division=0)),
            "f1": float(f1_score(y_true, y_pred, zero_division=0)),
            "specificity": spec,
            "fpr": fpr,
            "fnr": fnr,
            "pr_auc_avg_precision": float(average_precision_score(y_true, y_prob)) if y_true.sum() > 0 else np.nan,
            "roc_auc": float(roc_auc_score(y_true, y_prob)) if (0 < y_true.sum() < len(y_true)) else np.nan,
            "brier_score": float(brier_score_loss(y_true, y_prob)),
            "ece_10bin": float(ece),
        },
        "cal_bins": cal_bins,
    }


def compute_reg_full(y_true: np.ndarray, y_pred: np.ndarray) -> Dict[str, Any]:
    if len(y_true) == 0:
        return {
            "n_samples": 0, "mae_minutes": np.nan, "rmse_minutes": np.nan,
            "median_ae_minutes": np.nan, "r2": np.nan, "mean_signed_error_min": np.nan,
        }
    err = y_pred - y_true  # positive = predicted too late
    return {
        "n_samples": int(len(y_true)),
        "mae_minutes": float(mean_absolute_error(y_true, y_pred)),
        "rmse_minutes": float(root_mean_squared_error(y_true, y_pred)),
        "median_ae_minutes": float(median_absolute_error(y_true, y_pred)),
        "r2": float(r2_score(y_true, y_pred)) if len(y_true) > 1 else np.nan,
        "mean_signed_error_min": float(np.mean(err)),
    }


def run_locked_test_evaluation() -> Dict[str, Any]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    PLOTS_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Record BEFORE hashes
    tracked_files = {
        "p55_classifier": ROOT / "ml/models/phase_5_5/selected/classifier.joblib",
        "p55_regressor": ROOT / "ml/models/phase_5_5/selected/regressor.joblib",
        "p55_inference_config": ROOT / "ml/models/phase_5_5/selected/inference_config.json",
        "p4_classifier": ROOT / "ml/models/selected/classifier.joblib",
        "p4_regressor": ROOT / "ml/models/selected/regressor.joblib",
        "test_classification_csv": ROOT / "ml/processed/test/classification_dataset.csv",
        "test_regression_csv": ROOT / "ml/processed/test/regression_ttf_dataset.csv",
    }
    before_hashes = {k: sha256_file(p) for k, p in tracked_files.items()}

    # 2. Verify frozen config
    inf_cfg = json.loads(tracked_files["p55_inference_config"].read_text(encoding="utf-8"))
    feat_cols = list(inf_cfg["feature_schema"])
    assert len(feat_cols) == 38, f"Expected 38 features, got {len(feat_cols)}"
    p55_thr = float(inf_cfg["selected_threshold"])
    p55_k = int(inf_cfg["temporal_persistence"]["min_consecutive"])
    clip_min, clip_max = float(inf_cfg["regression_clip_bounds_minutes"][0]), float(inf_cfg["regression_clip_bounds_minutes"][1])
    assert abs(p55_thr - 0.30) < 1e-9, f"Expected 0.30 threshold, got {p55_thr}"
    assert p55_k == 1, f"Expected k=1, got {p55_k}"

    p4_cls_meta = json.loads((ROOT / "ml/models/selected/classifier_metadata.json").read_text(encoding="utf-8"))
    p4_thr = float(p4_cls_meta["selected_threshold"])
    assert abs(p4_thr - 0.15) < 1e-9

    p55_cls = joblib.load(tracked_files["p55_classifier"])
    p55_reg = joblib.load(tracked_files["p55_regressor"])
    p4_cls = joblib.load(tracked_files["p4_classifier"])
    p4_reg = joblib.load(tracked_files["p4_regressor"])

    assert list(p55_cls.feature_names_in_) == feat_cols
    assert list(p55_reg.feature_names_in_) == feat_cols

    # 3. Verify event splits & test integrity
    tr_ev = set(pd.read_csv(ROOT / "ml/processed/train/classification_dataset.csv", usecols=["event_id"])["event_id"].unique())
    va_ev = set(pd.read_csv(ROOT / "ml/processed/validation/classification_dataset.csv", usecols=["event_id"])["event_id"].unique())
    te_cls = pd.read_csv(tracked_files["test_classification_csv"])
    te_reg = pd.read_csv(tracked_files["test_regression_csv"])
    te_ev = sorted(te_cls["event_id"].unique())
    assert len(te_ev) == 15
    assert len(tr_ev & set(te_ev)) == 0 and len(va_ev & set(te_ev)) == 0
    assert len(te_cls) == 15393
    assert int(te_cls["will_cross_within_120min"].sum()) == 504
    assert len(te_reg) == 504

    X_te_cls = te_cls[feat_cols]
    y_te_cls = te_cls["will_cross_within_120min"].to_numpy(dtype=int)
    X_te_reg = te_reg[feat_cols]
    y_te_reg = te_reg["ttf_minutes"].to_numpy(dtype=float)

    # 4. Evaluate Phase 5.5 (uncalibrated, thr=0.30, k=1) & Phase 4 (thr=0.15, k=1)
    p55_prob = p55_cls.predict_proba(X_te_cls)[:, 1]
    p4_prob = p4_cls.predict_proba(X_te_cls)[:, 1]

    p55_cls_res = compute_cls_full(y_te_cls, p55_prob, p55_thr)
    p4_cls_res = compute_cls_full(y_te_cls, p4_prob, p4_thr)

    cls_metrics_df = pd.DataFrame([
        {"model": "phase_5_5_rf_d8_l10", **p55_cls_res["metrics"]},
        {"model": "phase_4_rf_d10_l5", **p4_cls_res["metrics"]},
    ])
    cls_metrics_df.to_csv(OUT_DIR / "classifier_test_metrics.csv", index=False)

    # Early warning & False alarms (strict 120-min horizon, k=1)
    te_ew_55 = te_cls[["event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes"]].copy()
    te_ew_55["prob_cross"] = p55_prob
    te_ew_55["pred_warn"] = apply_temporal_persistence(te_ew_55, "prob_cross", threshold=p55_thr, min_consecutive=p55_k)
    ew55_summary, ew55_series = evaluate_early_warning(te_ew_55, "pred_warn", horizon_minutes=120.0)

    te_ew_4 = te_cls[["event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes"]].copy()
    te_ew_4["prob_cross"] = p4_prob
    te_ew_4["pred_warn"] = apply_temporal_persistence(te_ew_4, "prob_cross", threshold=p4_thr, min_consecutive=1)
    ew4_summary, ew4_series = evaluate_early_warning(te_ew_4, "pred_warn", horizon_minutes=120.0)

    # Enrich series tables with max_prob, too_late / out_of_horizon flags
    max_probs = te_ew_55.groupby(["event_id", "node_id"])["prob_cross"].max().rename("max_prob")
    ew55_series = ew55_series.merge(max_probs, on=["event_id", "node_id"], how="left")
    ew55_series["node_status"] = np.where(ew55_series["node_id"] == 6, "advisory_only", "normal_evaluation")
    ew55_series["missed_in_horizon"] = np.where(
        (ew55_series["is_crossing_series"] == 1) & (ew55_series["detected_in_horizon"] == 0), 1, 0
    )
    ew55_series["warned_outside_horizon_only"] = np.where(
        (ew55_series["is_crossing_series"] == 1) & (ew55_series["detected_in_horizon"] == 0) & (ew55_series["n_pre_horizon_warn_obs"] > 0), 1, 0
    )

    ew55_crossing = ew55_series[ew55_series["is_crossing_series"] == 1].copy()
    ew55_noncross = ew55_series[ew55_series["is_crossing_series"] == 0].copy()
    ew55_crossing.to_csv(OUT_DIR / "event_node_early_warning_results.csv", index=False)
    ew55_noncross.to_csv(OUT_DIR / "event_node_false_alarm_results.csv", index=False)

    # 5. Evaluate Regressors
    p55_reg_pred = clip_ttf_predictions(p55_reg.predict(X_te_reg), clip_min, clip_max)
    p4_reg_pred = clip_ttf_predictions(p4_reg.predict(X_te_reg), clip_min, clip_max)

    m_reg_55 = compute_reg_full(y_te_reg, p55_reg_pred)
    m_reg_4 = compute_reg_full(y_te_reg, p4_reg_pred)
    pd.DataFrame([
        {"model": "phase_5_5_hist_gb_log1p", **m_reg_55},
        {"model": "phase_4_hist_gb", **m_reg_4},
    ]).to_csv(OUT_DIR / "regression_test_metrics.csv", index=False)

    # Regression by TTF range
    te_reg_eval = te_reg[["event_id", "node_id", "ttf_minutes"]].copy()
    te_reg_eval["pred_p55"] = p55_reg_pred
    te_reg_eval["pred_p4"] = p4_reg_pred
    te_reg_eval["ttf_range"] = te_reg_eval["ttf_minutes"].apply(_ttf_bucket)
    range_rows: List[Dict[str, Any]] = []
    for mlabel, col in [("phase_5_5_hist_gb_log1p", "pred_p55"), ("phase_4_hist_gb", "pred_p4")]:
        for b in ["5-30 min", "30-60 min", "60-90 min", "90-120 min"]:
            gb = te_reg_eval[te_reg_eval["ttf_range"] == b]
            mb = compute_reg_full(gb["ttf_minutes"].to_numpy(float), gb[col].to_numpy(float))
            range_rows.append({"model": mlabel, "ttf_range": b, **mb})
    range_df = pd.DataFrame(range_rows)
    range_df.to_csv(OUT_DIR / "regression_error_by_ttf_range.csv", index=False)

    # 6. Per-Node Reliability (Phase 5.5)
    node_rows: List[Dict[str, Any]] = []
    for nid in sorted(te_cls["node_id"].unique()):
        gc = te_ew_55[te_ew_55["node_id"] == nid]
        gs = ew55_series[ew55_series["node_id"] == nid]
        gr = te_reg_eval[te_reg_eval["node_id"] == nid]
        mc_n = compute_cls_full(gc["will_cross_within_120min"].to_numpy(int), gc["prob_cross"].to_numpy(float), p55_thr)["metrics"]
        mr_n = compute_reg_full(gr["ttf_minutes"].to_numpy(float), gr["pred_p55"].to_numpy(float))
        cross_s = gs[gs["is_crossing_series"] == 1]
        noncross_s = gs[gs["is_crossing_series"] == 0]
        node_rows.append({
            "node_id": int(nid),
            "evaluation_status": "advisory_only" if int(nid) == 6 else "normal_evaluation",
            "n_crossing_events": int(len(cross_s)),
            "n_positive_rows": mc_n["n_positives"],
            "n_negative_rows": mc_n["n_negatives"],
            "pr_auc": mc_n["pr_auc_avg_precision"],
            "precision": mc_n["precision"],
            "recall": mc_n["recall"],
            "f1": mc_n["f1"],
            "detected_series": int(cross_s["detected_in_horizon"].sum()),
            "useful_30m_series": int(cross_s["useful_30m"].sum()),
            "useful_30m_rate": float(cross_s["useful_30m"].mean()) if len(cross_s) > 0 else np.nan,
            "n_non_crossing_series": int(len(noncross_s)),
            "false_alarm_series": int(noncross_s["false_alarm_series"].sum()),
            "false_alarm_series_rate": float(noncross_s["false_alarm_series"].mean()) if len(noncross_s) > 0 else np.nan,
            "reg_mae_minutes": mr_n["mae_minutes"],
            "reg_bias_minutes": mr_n["mean_signed_error_min"],
        })
    node_df = pd.DataFrame(node_rows)
    node_df.to_csv(OUT_DIR / "per_node_reliability.csv", index=False)

    # 7. Test Event Summary (15 events)
    ev_rows: List[Dict[str, Any]] = []
    for eid in te_ev:
        ge = te_ew_55[te_ew_55["event_id"] == eid]
        gs = ew55_series[ew55_series["event_id"] == eid]
        gr = te_reg_eval[te_reg_eval["event_id"] == eid]
        cross_s = gs[gs["is_crossing_series"] == 1]
        noncross_s = gs[gs["is_crossing_series"] == 0]
        mc_e = compute_cls_full(ge["will_cross_within_120min"].to_numpy(int), ge["prob_cross"].to_numpy(float), p55_thr)["metrics"]
        mr_e = compute_reg_full(gr["ttf_minutes"].to_numpy(float), gr["pred_p55"].to_numpy(float))
        ev_rows.append({
            "event_id": str(eid),
            "is_crossing_event": int(len(cross_s) > 0),
            "crossing_nodes": int(len(cross_s)),
            "detected_in_horizon_nodes": int(cross_s["detected_in_horizon"].sum()),
            "useful_30m_nodes": int(cross_s["useful_30m"].sum()),
            "false_alarm_nodes": int(noncross_s["false_alarm_series"].sum()),
            "cls_tp": mc_e["tp"],
            "cls_fp": mc_e["fp"],
            "cls_fn": mc_e["fn"],
            "cls_precision": mc_e["precision"],
            "cls_recall": mc_e["recall"],
            "reg_mae_minutes": mr_e["mae_minutes"],
            "reg_bias_minutes": mr_e["mean_signed_error_min"],
        })
    ev_df = pd.DataFrame(ev_rows)
    ev_df.to_csv(OUT_DIR / "test_event_summary.csv", index=False)

    # 8. Phase 4 vs Phase 5.5 Side-by-Side Comparison
    def _bias_for(mlabel: str, b: str) -> float:
        return float(range_df[(range_df["model"] == mlabel) & (range_df["ttf_range"] == b)]["mean_signed_error_min"].iloc[0])

    comp_rows = [
        ("cls_threshold", p4_thr, p55_thr),
        ("cls_pr_auc", p4_cls_res["metrics"]["pr_auc_avg_precision"], p55_cls_res["metrics"]["pr_auc_avg_precision"]),
        ("cls_roc_auc", p4_cls_res["metrics"]["roc_auc"], p55_cls_res["metrics"]["roc_auc"]),
        ("cls_brier_score", p4_cls_res["metrics"]["brier_score"], p55_cls_res["metrics"]["brier_score"]),
        ("cls_precision", p4_cls_res["metrics"]["precision"], p55_cls_res["metrics"]["precision"]),
        ("cls_recall", p4_cls_res["metrics"]["recall"], p55_cls_res["metrics"]["recall"]),
        ("cls_f1", p4_cls_res["metrics"]["f1"], p55_cls_res["metrics"]["f1"]),
        ("cls_fpr", p4_cls_res["metrics"]["fpr"], p55_cls_res["metrics"]["fpr"]),
        ("ew_event_node_detection_rate_in_horizon", ew4_summary["event_node_detection_rate"], ew55_summary["event_node_detection_rate"]),
        ("ew_useful_15m_rate", ew4_summary["useful_15m_rate"], ew55_summary["useful_15m_rate"]),
        ("ew_useful_30m_rate", ew4_summary["useful_30m_rate"], ew55_summary["useful_30m_rate"]),
        ("ew_useful_60m_rate", ew4_summary["useful_60m_rate"], ew55_summary["useful_60m_rate"]),
        ("ew_false_alarm_series_rate", ew4_summary["false_alarm_series_rate"], ew55_summary["false_alarm_series_rate"]),
        ("ew_lead_time_median_min", ew4_summary["lead_time_median_min"], ew55_summary["lead_time_median_min"]),
        ("reg_mae_minutes", m_reg_4["mae_minutes"], m_reg_55["mae_minutes"]),
        ("reg_rmse_minutes", m_reg_4["rmse_minutes"], m_reg_55["rmse_minutes"]),
        ("reg_median_ae_minutes", m_reg_4["median_ae_minutes"], m_reg_55["median_ae_minutes"]),
        ("reg_r2", m_reg_4["r2"], m_reg_55["r2"]),
        ("reg_mean_signed_error_min", m_reg_4["mean_signed_error_min"], m_reg_55["mean_signed_error_min"]),
        ("reg_bias_5_30_min", _bias_for("phase_4_hist_gb", "5-30 min"), _bias_for("phase_5_5_hist_gb_log1p", "5-30 min")),
        ("reg_bias_30_60_min", _bias_for("phase_4_hist_gb", "30-60 min"), _bias_for("phase_5_5_hist_gb_log1p", "30-60 min")),
        ("reg_bias_60_90_min", _bias_for("phase_4_hist_gb", "60-90 min"), _bias_for("phase_5_5_hist_gb_log1p", "60-90 min")),
        ("reg_bias_90_120_min", _bias_for("phase_4_hist_gb", "90-120 min"), _bias_for("phase_5_5_hist_gb_log1p", "90-120 min")),
    ]
    comp_df = pd.DataFrame(
        [{"metric": m, "phase_4_baseline": v4, "phase_5_5_frozen": v55, "delta_p55_minus_p4": v55 - v4} for m, v4, v55 in comp_rows]
    )
    comp_df.to_csv(OUT_DIR / "phase_4_vs_phase_5_5_comparison.csv", index=False)

    # 9. Verify AFTER hashes
    after_hashes = {k: sha256_file(p) for k, p in tracked_files.items()}
    hash_rows = []
    for k, p in tracked_files.items():
        match = before_hashes[k] == after_hashes[k]
        assert match, f"Hash mismatch detected for {k}!"
        hash_rows.append({
            "artifact_key": k,
            "path": str(p.relative_to(ROOT)).replace("\\", "/"),
            "sha256_before": before_hashes[k],
            "sha256_after": after_hashes[k],
            "hashes_match": match,
        })
    pd.DataFrame(hash_rows).to_csv(OUT_DIR / "artifact_hashes_before_after.csv", index=False)

    # 10. Generate all required plots
    _make_plots(
        y_te_cls, p55_prob, p4_prob, p55_thr, p4_thr,
        p55_cls_res["cal_bins"], ew55_crossing, ew4_summary, ew55_summary,
        node_df, y_te_reg, p55_reg_pred, p4_reg_pred, range_df
    )

    print("=== PHASE 6 LOCKED TEST EVALUATION SUMMARY ===")
    print("Phase 5.5 Cls:", p55_cls_res["metrics"])
    print("Phase 4   Cls:", p4_cls_res["metrics"])
    print("Phase 5.5 EW :", ew55_summary)
    print("Phase 4   EW :", ew4_summary)
    print("Phase 5.5 Reg:", m_reg_55)
    print("Phase 4   Reg:", m_reg_4)
    print("\n--- Per-Node (Phase 5.5) ---")
    print(node_df.to_string(index=False))
    print("\n--- TTF Range (Phase 5.5 vs Phase 4) ---")
    print(range_df.to_string(index=False))

    return {"p55_cls": p55_cls_res["metrics"], "p55_ew": ew55_summary, "p55_reg": m_reg_55}


def _make_plots(
    y_te_cls: np.ndarray, p55_prob: np.ndarray, p4_prob: np.ndarray,
    p55_thr: float, p4_thr: float, cal_bins: pd.DataFrame,
    ew55_crossing: pd.DataFrame, ew4_sum: Dict[str, Any], ew55_sum: Dict[str, Any],
    node_df: pd.DataFrame, y_te_reg: np.ndarray, p55_reg_pred: np.ndarray,
    p4_reg_pred: np.ndarray, range_df: pd.DataFrame,
) -> None:
    # 1. PR Curve
    fig, ax = plt.subplots(figsize=(7.5, 5.5))
    PrecisionRecallDisplay.from_predictions(y_te_cls, p55_prob, name=f"Phase 5.5 (AP={average_precision_score(y_te_cls, p55_prob):.3f})", ax=ax)
    PrecisionRecallDisplay.from_predictions(y_te_cls, p4_prob, name=f"Phase 4 (AP={average_precision_score(y_te_cls, p4_prob):.3f})", ax=ax)
    ax.set_title("Locked Test Partition: Precision-Recall Curve")
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "01_precision_recall_curve.png", dpi=150)
    plt.close(fig)

    # 2. ROC Curve
    fig, ax = plt.subplots(figsize=(7.5, 5.5))
    RocCurveDisplay.from_predictions(y_te_cls, p55_prob, name=f"Phase 5.5 (AUC={roc_auc_score(y_te_cls, p55_prob):.3f})", ax=ax)
    RocCurveDisplay.from_predictions(y_te_cls, p4_prob, name=f"Phase 4 (AUC={roc_auc_score(y_te_cls, p4_prob):.3f})", ax=ax)
    ax.set_title("Locked Test Partition: ROC Curve")
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "02_roc_curve.png", dpi=150)
    plt.close(fig)

    # 3. Reliability Diagram
    fig, ax = plt.subplots(figsize=(7, 5.5))
    sub = cal_bins[cal_bins["n_samples"] > 0]
    ax.plot(sub["mean_predicted_prob"], sub["observed_positive_rate"], "o-", label="Phase 5.5 Uncalibrated")
    ax.plot([0, 1], [0, 1], "k--", alpha=0.6, label="Perfect Calibration")
    ax.set_xlabel("Mean Predicted Score")
    ax.set_ylabel("Observed Positive Rate")
    ax.set_title("Locked Test Partition: Reliability Diagram (10 Bins)")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "03_reliability_diagram.png", dpi=150)
    plt.close(fig)

    # 4. Confusion Matrices
    fig, axes = plt.subplots(1, 2, figsize=(10.5, 4.3))
    for ax, (lbl, prob, thr) in zip(axes, [("Phase 5.5 (thr=0.30)", p55_prob, p55_thr), ("Phase 4 (thr=0.15)", p4_prob, p4_thr)]):
        cm = confusion_matrix(y_te_cls, (prob >= thr).astype(int), labels=[0, 1])
        ConfusionMatrixDisplay(cm, display_labels=["No Cross", "Cross<=120m"]).plot(ax=ax, colorbar=False, cmap="Blues", values_format="d")
        ax.set_title(f"Test: {lbl}")
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "04_confusion_matrix.png", dpi=150)
    plt.close(fig)

    # 5. Lead-Time Distribution
    fig, ax = plt.subplots(figsize=(8, 5))
    lt = ew55_crossing["lead_time_min"].dropna()
    ax.hist(lt, bins=np.arange(0, 125, 15), edgecolor="black", alpha=0.8)
    for x, lbl in [(15, "15m"), (30, "30m"), (60, "60m")]:
        ax.axvline(x, linestyle="--", label=lbl)
    ax.set_xlabel("Valid In-Horizon Lead Time (minutes)")
    ax.set_ylabel("Crossing Event-Node Series Count")
    ax.set_title("Locked Test Partition: Early-Warning Lead Time (Phase 5.5, thr=0.30)")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "05_lead_time_distribution.png", dpi=150)
    plt.close(fig)

    # 6. False-Alarm Distribution by Node
    fig, ax = plt.subplots(figsize=(8, 5))
    x = np.arange(len(node_df))
    ax.bar(x, node_df["false_alarm_series_rate"], color=["#d95f02" if s == "advisory_only" else "#1b9e77" for s in node_df["evaluation_status"]])
    ax.set_xticks(x, [f"Node {n}" for n in node_df["node_id"]])
    ax.set_ylim(0, 1.05)
    ax.set_ylabel("False-Alarm Series Rate")
    ax.set_title("Locked Test Partition: False-Alarm Series Rate by Node (Phase 5.5)")
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "06_false_alarm_by_node.png", dpi=150)
    plt.close(fig)

    # 7. Regression Pred vs Actual
    fig, ax = plt.subplots(figsize=(7, 6))
    ax.scatter(y_te_reg, p55_reg_pred, alpha=0.55, s=22, label="Phase 5.5 (log1p HistGB)")
    ax.plot([5, 120], [5, 120], "r--", label="Ideal y = x")
    ax.set_xlabel("Actual TTF (minutes)")
    ax.set_ylabel("Predicted TTF (minutes)")
    ax.set_title("Locked Test Partition: Predicted vs. Actual TTF")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "07_regression_pred_vs_actual.png", dpi=150)
    plt.close(fig)

    # 8. Regression Residuals
    fig, ax = plt.subplots(figsize=(8, 5))
    err55 = p55_reg_pred - y_te_reg
    ax.scatter(y_te_reg, err55, alpha=0.55, s=22)
    ax.axhline(0, color="red", linestyle="--")
    ax.set_xlabel("Actual TTF (minutes)")
    ax.set_ylabel("Prediction Error: Pred - Actual (minutes)")
    ax.set_title("Locked Test Partition: Regression Residuals (Phase 5.5)")
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "08_regression_residuals.png", dpi=150)
    plt.close(fig)

    # 9. Regression Error by TTF Range
    fig, ax = plt.subplots(figsize=(9, 5))
    buckets = ["5-30 min", "30-60 min", "60-90 min", "90-120 min"]
    xb = np.arange(len(buckets))
    b55 = [float(range_df[(range_df["model"] == "phase_5_5_hist_gb_log1p") & (range_df["ttf_range"] == b)]["mean_signed_error_min"].iloc[0]) for b in buckets]
    b4 = [float(range_df[(range_df["model"] == "phase_4_hist_gb") & (range_df["ttf_range"] == b)]["mean_signed_error_min"].iloc[0]) for b in buckets]
    ax.bar(xb - 0.18, b4, width=0.35, label="Phase 4 HistGB")
    ax.bar(xb + 0.18, b55, width=0.35, label="Phase 5.5 log1p HistGB")
    ax.axhline(0, color="black", linewidth=0.9)
    ax.set_xticks(xb, buckets)
    ax.set_ylabel("Mean Signed Error: Pred - Actual (minutes)")
    ax.set_title("Locked Test Partition: Regression Bias by TTF Range")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "09_regression_error_by_ttf_range.png", dpi=150)
    plt.close(fig)

    # 10. Phase 4 vs Phase 5.5 Comparison
    fig, ax = plt.subplots(figsize=(9, 5))
    labels = ["In-Horizon\nDetection", "Useful\n>=30m", "False-Alarm\nSeries Rate", "Row\nPrecision"]
    v4 = [ew4_sum["event_node_detection_rate"], ew4_sum["useful_30m_rate"], ew4_sum["false_alarm_series_rate"], float(precision_score(y_te_cls, (p4_prob >= p4_thr).astype(int)))]
    v55 = [ew55_sum["event_node_detection_rate"], ew55_sum["useful_30m_rate"], ew55_sum["false_alarm_series_rate"], float(precision_score(y_te_cls, (p55_prob >= p55_thr).astype(int)))]
    xc = np.arange(len(labels))
    ax.bar(xc - 0.18, v4, width=0.35, label="Phase 4 Baseline (thr=0.15)")
    ax.bar(xc + 0.18, v55, width=0.35, label="Phase 5.5 Frozen (thr=0.30)")
    ax.set_xticks(xc, labels)
    ax.set_ylim(0, 1.1)
    ax.set_ylabel("Rate")
    ax.set_title("Locked Test Partition: Phase 4 vs. Phase 5.5 Early-Warning Comparison")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(PLOTS_DIR / "10_phase4_vs_phase55_comparison.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    run_locked_test_evaluation()
