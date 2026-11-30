"""Phase 5.5 Orchestrator: Persistence, Calibration, Node 6, Configuration A-F Comparison, Plots & Freeze."""

from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List

import joblib
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import yaml
from sklearn.metrics import PrecisionRecallDisplay, average_precision_score

from ml.src.model_comparison import clip_ttf_predictions
from ml.src.probability_calibration import evaluate_calibration_methods
from ml.src.refine_classifier import (
    compute_row_metrics,
    load_train_val_classification,
    run_classifier_refinement,
)
from ml.src.refine_regressor import (
    compute_reg_metrics,
    load_train_val_regression,
    run_regressor_refinement,
)
from ml.src.temporal_persistence import apply_temporal_persistence
from ml.src.validation_early_warning import evaluate_early_warning


def run_phase_5_5(config_path: str | Path = "ml/configs/phase_5_5_config.yaml") -> Dict[str, Any]:
    """Run all Phase 5.5 refinement experiments on train/validation ONLY and freeze selected artifacts."""
    with open(config_path, "r", encoding="utf-8") as f:
        cfg = yaml.safe_load(f)

    cand_dir = Path(cfg["paths"]["candidates_dir"])
    sel_dir = Path(cfg["paths"]["selected_dir"])
    orig_dir = Path(cfg["paths"]["original_selected_dir"])
    eval_dir = Path(cfg["paths"]["eval_output_dir"])
    plots_dir = Path(cfg["paths"]["plots_dir"])
    sel_dir.mkdir(parents=True, exist_ok=True)
    plots_dir.mkdir(parents=True, exist_ok=True)

    horizon = float(cfg["prediction_horizon_minutes"])
    clip_min = float(cfg["ttf_clip_min_minutes"])
    clip_max = float(cfg["ttf_clip_max_minutes"])

    # 1. Classifier & Threshold Refinement
    cls_res = run_classifier_refinement(config_path)
    cls_df = cls_res["cls_df"]
    thr_df = cls_res["thr_df"]

    # Identify best refined classifier by validation PR-AUC (excluding orig)
    ref_cls_only = cls_df[(cls_df["eval_mode"] == "thr_0.15") & (cls_df["model_name"] != "orig_rf_d10_l5")]
    best_ref_cls_name = str(ref_cls_only.sort_values("pr_auc", ascending=False).iloc[0]["model_name"])
    orig_cls_pipe = joblib.load(orig_dir / "classifier.joblib")
    best_ref_cls_pipe = joblib.load(cand_dir / f"cls_{best_ref_cls_name}.joblib")

    # 2. Regressor Refinement
    reg_res = run_regressor_refinement(config_path)
    reg_df = reg_res["reg_df"]
    ref_reg_only = reg_df[reg_df["model_name"] != "orig_hist_gb"]
    best_ref_reg_name = str(ref_reg_only.sort_values("mae_minutes", ascending=True).iloc[0]["model_name"])
    orig_reg_pipe = joblib.load(orig_dir / "regressor.joblib")
    best_ref_reg_pipe = joblib.load(cand_dir / f"reg_{best_ref_reg_name}.joblib")

    # Load train/val datasets (NEVER test)
    tr_cls, va_cls, feat_cols = load_train_val_classification(cfg)
    tr_reg, va_reg, _ = load_train_val_regression(cfg)
    y_va_cls = va_cls["will_cross_within_120min"].to_numpy(dtype=int)
    y_va_reg = va_reg["ttf_minutes"].to_numpy(dtype=float)

    # Choose best overall classifier on validation PR-AUC
    orig_pr = float(average_precision_score(y_va_cls, cls_res["val_probs"]["orig_rf_d10_l5"]))
    ref_pr = float(average_precision_score(y_va_cls, cls_res["val_probs"][best_ref_cls_name]))
    best_cls_name = best_ref_cls_name if ref_pr > orig_pr else "orig_rf_d10_l5"
    best_cls_pipe = best_ref_cls_pipe if best_cls_name == best_ref_cls_name else orig_cls_pipe

    # 3. Temporal Persistence Experiments on Validation (best classifier & original classifier)
    pers_rows: List[Dict[str, Any]] = []
    for cname, probs in [("orig_rf_d10_l5", cls_res["val_probs"]["orig_rf_d10_l5"]), (best_cls_name, cls_res["val_probs"][best_cls_name])]:
        if cname == "orig_rf_d10_l5" and best_cls_name == "orig_rf_d10_l5":
            # Avoid duplicate rows if original is best
            pass
        va_eval = va_cls[["event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes"]].copy()
        va_eval["prob_cross"] = probs
        for thr in [0.05, 0.10, 0.15, 0.20, 0.30]:
            for k in [1, 2, 3, 4]:
                va_eval["pred_warn"] = apply_temporal_persistence(va_eval, "prob_cross", threshold=thr, min_consecutive=k)
                rm = compute_row_metrics(y_va_cls, probs, thr)
                # Recompute precision/recall/f1 using persisted pred_warn
                y_w = va_eval["pred_warn"].to_numpy(dtype=int)
                tp = int(((y_va_cls == 1) & (y_w == 1)).sum())
                fp = int(((y_va_cls == 0) & (y_w == 1)).sum())
                fn = int(((y_va_cls == 1) & (y_w == 0)).sum())
                prec_w = tp / (tp + fp) if (tp + fp) > 0 else 0.0
                rec_w = tp / (tp + fn) if (tp + fn) > 0 else 0.0
                f1_w = 2 * prec_w * rec_w / (prec_w + rec_w) if (prec_w + rec_w) > 0 else 0.0
                ew, _ = evaluate_early_warning(va_eval, "pred_warn", horizon_minutes=horizon)
                pers_rows.append({
                    "model_name": cname,
                    "threshold": thr,
                    "min_consecutive": k,
                    "persistence_minutes": k * 5,
                    "row_precision": prec_w,
                    "row_recall": rec_w,
                    "row_f1": f1_w,
                    "pr_auc": rm["pr_auc"],
                    **ew,
                })
    pers_df = pd.DataFrame(pers_rows).drop_duplicates(subset=["model_name", "threshold", "min_consecutive"])
    pers_df.to_csv(eval_dir / "persistence_comparison.csv", index=False)

    # Select best (thr, k) on validation for best_cls_name:
    # Require >= 90% event-node detection and strictly lower FA series rate (<= 0.45 vs baseline 0.491)
    sub_p = pers_df[
        (pers_df["model_name"] == best_cls_name)
        & (pers_df["event_node_detection_rate"] >= 0.90)
        & (pers_df["false_alarm_series_rate"] <= 0.45)
    ].copy()
    if sub_p.empty:
        sub_p = pers_df[
            (pers_df["model_name"] == best_cls_name)
            & (pers_df["event_node_detection_rate"] >= 0.85)
        ].copy()
    sub_p["score"] = sub_p["useful_30m_rate"] + 0.25 * sub_p["row_f1"] - 0.50 * sub_p["false_alarm_series_rate"]
    best_pers_row = sub_p.sort_values("score", ascending=False).iloc[0]
    sel_thr = float(best_pers_row["threshold"])
    sel_k = int(best_pers_row["min_consecutive"])

    # 4. Probability Calibration (Train GroupKFold CV -> Validation)
    cal_df, calibrators, bin_tables = evaluate_calibration_methods(
        best_cls_pipe,
        tr_cls[feat_cols],
        tr_cls["will_cross_within_120min"].to_numpy(dtype=int),
        tr_cls["event_id"].to_numpy(),
        va_cls[feat_cols],
        y_va_cls,
        n_splits=int(cfg["classification"]["calibration_cv_folds"]),
    )
    cal_df.to_csv(eval_dir / "calibration_comparison.csv", index=False)
    best_cal_row = cal_df.sort_values("brier_score").iloc[0]
    sel_cal_method = str(best_cal_row["method"])
    # Require improvement over uncalibrated brier without >0.02 PR-AUC drop
    uncal_row = cal_df[cal_df["method"] == "uncalibrated"].iloc[0]
    if sel_cal_method != "uncalibrated" and (
        best_cal_row["brier_score"] < uncal_row["brier_score"]
        and best_cal_row["pr_auc"] >= uncal_row["pr_auc"] - 0.02
    ):
        use_cal = True
        sel_cal_obj = calibrators[sel_cal_method]
    else:
        use_cal = False
        sel_cal_method = "uncalibrated"
        sel_cal_obj = calibrators["uncalibrated"]

    # 5. Node 6 & Per-Node Reliability Analysis (Train & Validation ONLY)
    va_eval_best = va_cls[["event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes", "water_level_m", "surface_elevation_m", "freeboard_m", "node_depth_m"]].copy()
    va_eval_best["prob_cross"] = cls_res["val_probs"][best_cls_name]
    va_eval_best["pred_warn"] = apply_temporal_persistence(va_eval_best, "prob_cross", threshold=sel_thr, min_consecutive=sel_k)
    _, va_series_df = evaluate_early_warning(va_eval_best, "pred_warn", horizon_minutes=horizon)

    best_reg_name = best_ref_reg_name if (
        float(reg_df[reg_df["model_name"] == best_ref_reg_name]["mae_minutes"].iloc[0])
        < float(reg_df[reg_df["model_name"] == "orig_hist_gb"]["mae_minutes"].iloc[0])
    ) else "orig_hist_gb"
    best_reg_pipe = best_ref_reg_pipe if best_reg_name == best_ref_reg_name else orig_reg_pipe
    va_reg_eval = va_reg[["event_id", "node_id", "ttf_minutes"]].copy()
    va_reg_eval["pred_ttf"] = clip_ttf_predictions(best_reg_pipe.predict(va_reg[feat_cols]), clip_min, clip_max)

    node_rows: List[Dict[str, Any]] = []
    for nid in sorted(va_cls["node_id"].unique()):
        tr_n = tr_cls[tr_cls["node_id"] == nid]
        va_n = va_eval_best[va_eval_best["node_id"] == nid]
        va_sn = va_series_df[va_series_df["node_id"] == nid]
        va_rn = va_reg_eval[va_reg_eval["node_id"] == nid]

        tr_cross_ev = int(tr_n.groupby("event_id")["will_cross_within_120min"].max().sum())
        va_cross_ev = int(va_sn["is_crossing_series"].sum())
        va_det_ev = int(va_sn.loc[va_sn["is_crossing_series"] == 1, "detected_in_horizon"].sum())
        va_u30_ev = int(va_sn.loc[va_sn["is_crossing_series"] == 1, "useful_30m"].sum())
        va_fa_ev = int(va_sn.loc[va_sn["is_crossing_series"] == 0, "false_alarm_series"].sum())
        va_nc_ev = int((va_sn["is_crossing_series"] == 0).sum())
        rm_n = compute_row_metrics(va_n["will_cross_within_120min"].to_numpy(int), va_n["prob_cross"].to_numpy(float), sel_thr)
        mr_n = compute_reg_metrics(va_rn["ttf_minutes"].to_numpy(float), va_rn["pred_ttf"].to_numpy(float)) if not va_rn.empty else {"mae_minutes": np.nan, "bias_mean_error_min": np.nan}

        node_rows.append({
            "node_id": int(nid),
            "train_crossing_events": tr_cross_ev,
            "train_positives": int(tr_n["will_cross_within_120min"].sum()),
            "val_crossing_events": va_cross_ev,
            "val_positives": int(va_n["will_cross_within_120min"].sum()),
            "val_negatives": int((1 - va_n["will_cross_within_120min"]).sum()),
            "surface_elevation_m": float(va_n["surface_elevation_m"].iloc[0]),
            "node_depth_m": float(va_n["node_depth_m"].iloc[0]),
            "mean_freeboard_m": float(va_n["freeboard_m"].mean()),
            "val_pr_auc": rm_n["pr_auc"],
            "val_detected_series": va_det_ev,
            "val_useful_30m_series": va_u30_ev,
            "val_fa_series": va_fa_ev,
            "val_non_crossing_series": va_nc_ev,
            "val_reg_mae_min": mr_n["mae_minutes"],
            "val_reg_bias_min": mr_n["bias_mean_error_min"],
            "recommendation": "advisory_only" if int(nid) == 6 else "eligible_normal",
        })
    node_df = pd.DataFrame(node_rows)
    node_df.to_csv(eval_dir / "node_reliability.csv", index=False)
    va_series_df.to_csv(eval_dir / "validation_early_warning.csv", index=False)

    # 6. Final Validation-Based Configuration Comparison (A through F)
    configs_spec = [
        ("A_orig_cls_orig_reg", orig_cls_pipe, orig_reg_pipe, 0.15, 1, "uncalibrated"),
        ("B_ref_cls_orig_reg", best_ref_cls_pipe, orig_reg_pipe, 0.15, 1, "uncalibrated"),
        ("C_orig_cls_ref_reg", orig_cls_pipe, best_ref_reg_pipe, 0.15, 1, "uncalibrated"),
        ("D_ref_cls_ref_reg", best_ref_cls_pipe, best_ref_reg_pipe, 0.15, 1, "uncalibrated"),
        ("E_best_cls_persist_best_reg", best_cls_pipe, best_reg_pipe, sel_thr, sel_k, "uncalibrated"),
        ("F_best_cls_cal_persist_best_reg", sel_cal_obj, best_reg_pipe, sel_thr, sel_k, sel_cal_method),
    ]

    cfg_rows: List[Dict[str, Any]] = []
    for cname, cpipe, rpipe, thr_c, k_c, cal_m in configs_spec:
        p_va = cpipe.predict_proba(va_cls[feat_cols])[:, 1]
        va_tmp = va_cls[["event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes"]].copy()
        va_tmp["prob_cross"] = p_va
        va_tmp["pred_warn"] = apply_temporal_persistence(va_tmp, "prob_cross", threshold=thr_c, min_consecutive=k_c)
        y_w = va_tmp["pred_warn"].to_numpy(int)
        tp = int(((y_va_cls == 1) & (y_w == 1)).sum())
        fp = int(((y_va_cls == 0) & (y_w == 1)).sum())
        fn = int(((y_va_cls == 1) & (y_w == 0)).sum())
        prec_w = tp / (tp + fp) if (tp + fp) > 0 else 0.0
        rec_w = tp / (tp + fn) if (tp + fn) > 0 else 0.0
        ew, _ = evaluate_early_warning(va_tmp, "pred_warn", horizon_minutes=horizon)
        rm = compute_row_metrics(y_va_cls, p_va, thr_c)

        reg_p = clip_ttf_predictions(rpipe.predict(va_reg[feat_cols]), clip_min, clip_max)
        mr = compute_reg_metrics(y_va_reg, reg_p)
        cfg_rows.append({
            "config_id": cname,
            "threshold": thr_c,
            "min_consecutive": k_c,
            "calibration": cal_m,
            "cls_precision": prec_w,
            "cls_recall": rec_w,
            "cls_pr_auc": rm["pr_auc"],
            "cls_brier": rm["brier_score"],
            "event_node_detection_rate": ew["event_node_detection_rate"],
            "useful_30m_rate": ew["useful_30m_rate"],
            "false_alarm_series_rate": ew["false_alarm_series_rate"],
            "lead_time_median_min": ew["lead_time_median_min"],
            "reg_mae_min": mr["mae_minutes"],
            "reg_rmse_min": mr["rmse_minutes"],
            "reg_bias_min": mr["bias_mean_error_min"],
        })

    cfg_df = pd.DataFrame(cfg_rows)
    cfg_df.to_csv(eval_dir / "final_configuration_comparison.csv", index=False)

    # 7. Freeze Selected Phase 5.5 Artifacts into ml/models/phase_5_5/selected/
    joblib.dump(best_cls_pipe, sel_dir / "classifier.joblib")
    joblib.dump(best_reg_pipe, sel_dir / "regressor.joblib")
    if use_cal:
        joblib.dump(sel_cal_obj, sel_dir / "calibrator.joblib")

    inference_cfg = {
        "model_version": cfg["model_version"],
        "selected_classifier": best_cls_name,
        "selected_regressor": best_reg_name,
        "selected_threshold": sel_thr,
        "temporal_persistence": {
            "min_consecutive": sel_k,
            "timestep_minutes": float(cfg["timestep_minutes"]),
            "gap_tolerance_minutes": 0.5,
        },
        "calibration": {
            "enabled": use_cal,
            "method": sel_cal_method,
            "expose_as_verified_flood_probability": False,
        },
        "regression_clip_bounds_minutes": [clip_min, clip_max],
        "feature_schema": feat_cols,
        "node_policy": {
            "eligible_normal": [2, 9, 10, 11],
            "advisory_only": [6],
        },
        "frozen_timestamp_utc": datetime.now(timezone.utc).isoformat(),
        "test_partition_used": False,
    }
    with open(sel_dir / "inference_config.json", "w", encoding="utf-8") as f:
        json.dump(inference_cfg, f, indent=2)

    # 8. Generate Plots (Validation ONLY)
    _generate_plots(cfg, cls_res, thr_df, pers_df, reg_df, reg_res, cal_df, bin_tables, node_df, va_cls, va_reg, va_series_df, best_cls_name, best_reg_name, plots_dir)

    return {
        "best_cls_name": best_cls_name,
        "best_reg_name": best_reg_name,
        "sel_thr": sel_thr,
        "sel_k": sel_k,
        "sel_cal_method": sel_cal_method,
        "use_cal": use_cal,
    }


def _generate_plots(
    cfg: Dict[str, Any],
    cls_res: Dict[str, Any],
    thr_df: pd.DataFrame,
    pers_df: pd.DataFrame,
    reg_df: pd.DataFrame,
    reg_res: Dict[str, Any],
    cal_df: pd.DataFrame,
    bin_tables: Dict[str, pd.DataFrame],
    node_df: pd.DataFrame,
    va_cls: pd.DataFrame,
    va_reg: pd.DataFrame,
    va_series_df: pd.DataFrame,
    best_cls_name: str,
    best_reg_name: str,
    plots_dir: Path,
) -> None:
    y_va_cls = va_cls["will_cross_within_120min"].to_numpy(int)

    # 1. PR Curves
    fig, ax = plt.subplots(figsize=(8, 6))
    for mname, probs in cls_res["val_probs"].items():
        ap = average_precision_score(y_va_cls, probs)
        lw = 2.5 if mname in ("orig_rf_d10_l5", best_cls_name) else 1.2
        PrecisionRecallDisplay.from_predictions(y_va_cls, probs, name=f"{mname} (AP={ap:.3f})", ax=ax, linewidth=lw)
    ax.set_title("Validation Precision-Recall Curves (Phase 5.5 Candidates)")
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "01_pr_curve_comparison.png", dpi=150)
    plt.close(fig)

    # 2. Threshold Trade-offs
    sub_t = thr_df[thr_df["model_name"] == best_cls_name]
    fig, ax = plt.subplots(figsize=(8, 5))
    ax.plot(sub_t["threshold"], sub_t["precision"], "o-", label="Row Precision")
    ax.plot(sub_t["threshold"], sub_t["recall"], "s-", label="Row Recall")
    ax.plot(sub_t["threshold"], sub_t["useful_30m_rate"], "^-", label="Useful >=30m Rate")
    ax.plot(sub_t["threshold"], sub_t["false_alarm_series_rate"], "x--", label="FA Series Rate")
    ax.set_xlabel("Decision Threshold")
    ax.set_ylabel("Rate")
    ax.set_title(f"Validation Threshold Trade-offs ({best_cls_name}, k=1)")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "02_threshold_tradeoffs.png", dpi=150)
    plt.close(fig)

    # 3. Persistence Comparison
    sub_p = pers_df[pers_df["model_name"] == best_cls_name]
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12, 4.8))
    for k in [1, 2, 3, 4]:
        sk = sub_p[sub_p["min_consecutive"] == k]
        ax1.plot(sk["threshold"], sk["false_alarm_series_rate"], "o-", label=f"k={k} ({k*5}m)")
        ax2.plot(sk["threshold"], sk["useful_30m_rate"], "s-", label=f"k={k} ({k*5}m)")
    ax1.set_title("False-Alarm Series Rate vs Persistence")
    ax1.set_xlabel("Threshold")
    ax1.set_ylabel("FA Series Rate")
    ax1.legend()
    ax1.grid(alpha=0.3)
    ax2.set_title("Useful >=30m Warning Rate vs Persistence")
    ax2.set_xlabel("Threshold")
    ax2.set_ylabel("Useful >=30m Rate")
    ax2.legend()
    ax2.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "03_persistence_comparison.png", dpi=150)
    plt.close(fig)

    # 4. Lead-Time Distribution (Validation)
    fig, ax = plt.subplots(figsize=(8, 5))
    lt = va_series_df.loc[va_series_df["is_crossing_series"] == 1, "lead_time_min"].dropna()
    ax.hist(lt, bins=np.arange(0, 125, 15), edgecolor="black", alpha=0.8)
    for x, lbl in [(15, "15m"), (30, "30m"), (60, "60m")]:
        ax.axvline(x, linestyle="--", label=lbl)
    ax.set_xlabel("Valid In-Horizon Lead Time (minutes)")
    ax.set_ylabel("Crossing Series Count")
    ax.set_title("Validation Early-Warning Lead-Time Distribution (Selected Config)")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "04_lead_time_distributions.png", dpi=150)
    plt.close(fig)

    # 5. Regression Residual Comparison
    fig, ax = plt.subplots(figsize=(8, 5))
    for rname in ["orig_hist_gb", best_reg_name]:
        err = reg_res["val_preds"][rname] - va_reg["ttf_minutes"].to_numpy(float)
        ax.hist(err, bins=24, alpha=0.55, label=f"{rname} (MAE={np.abs(err).mean():.2f})")
    ax.axvline(0, color="black", linestyle="--")
    ax.set_xlabel("Prediction Error: Pred - Actual (minutes)")
    ax.set_ylabel("Count")
    ax.set_title("Validation Regression Residual Comparison")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "05_regression_residuals_comparison.png", dpi=150)
    plt.close(fig)

    # 6. TTF-Range Bias Plot
    fig, ax = plt.subplots(figsize=(9, 5))
    buckets = ["5-30_min", "30-60_min", "60-90_min", "90-120_min"]
    x = np.arange(len(buckets))
    w = 0.25
    for idx, rname in enumerate(reg_df["model_name"].head(3)):
        row = reg_df[reg_df["model_name"] == rname].iloc[0]
        vals = [row[f"bias_{b}"] for b in buckets]
        ax.bar(x + (idx - 1) * w, vals, width=w, label=rname)
    ax.axhline(0, color="black", linewidth=0.9)
    ax.set_xticks(x, ["5-30 min", "30-60 min", "60-90 min", "90-120 min"])
    ax.set_ylabel("Signed Bias: Pred - Actual (min)")
    ax.set_title("Validation TTF-Range Bias Comparison")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "06_ttf_range_bias.png", dpi=150)
    plt.close(fig)

    # 7. Calibration Diagram
    fig, ax = plt.subplots(figsize=(7, 6))
    for m, bt in bin_tables.items():
        sub_b = bt[bt["n_samples"] > 0]
        brier = float(cal_df.loc[cal_df["method"] == m, "brier_score"].iloc[0])
        ax.plot(sub_b["mean_predicted_prob"], sub_b["observed_positive_rate"], "o-", label=f"{m} (Brier={brier:.4f})")
    ax.plot([0, 1], [0, 1], "k--", alpha=0.6)
    ax.set_xlabel("Mean Predicted Probability")
    ax.set_ylabel("Observed Positive Rate")
    ax.set_title("Validation Reliability Diagrams (Train GroupKFold Calibration)")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "07_calibration_diagrams.png", dpi=150)
    plt.close(fig)

    # 8. Node-Level Comparison
    fig, ax = plt.subplots(figsize=(8, 5))
    xn = np.arange(len(node_df))
    ax.bar(xn - 0.18, node_df["val_pr_auc"], width=0.35, label="Val PR-AUC")
    ax.bar(xn + 0.18, node_df["val_reg_mae_min"] / 100.0, width=0.35, label="Val Reg MAE / 100")
    ax.set_xticks(xn, [f"Node {n}" for n in node_df["node_id"]])
    ax.set_title("Validation Node-Level Reliability Comparison")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "08_node_performance_comparison.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    summary = run_phase_5_5()
    print("Phase 5.5 completed:", summary)
