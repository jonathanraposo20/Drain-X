"""Comprehensive Phase 4 evaluation: candidate comparison, per-node, event-level, two-stage, and plots."""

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
from sklearn.metrics import (
    ConfusionMatrixDisplay,
    PrecisionRecallDisplay,
    RocCurveDisplay,
    confusion_matrix,
)

from ml.src.model_comparison import (
    clip_ttf_predictions,
    compute_classification_metrics,
    compute_regression_metrics,
    load_partition_datasets,
    load_training_config,
)


def two_stage_predict(
    classifier: Any,
    regressor: Any,
    X: pd.DataFrame,
    threshold: float,
    clip_min: float = 5.0,
    clip_max: float = 120.0,
) -> pd.DataFrame:
    """Run two-stage surcharge prediction with input validity checking.

    Returns DataFrame with columns: ['status', 'prob_cross', 'pred_cross', 'pred_ttf_minutes'].
    """
    required_current = ["water_level_m", "surface_elevation_m", "freeboard_m"]
    valid_mask = np.ones(len(X), dtype=bool)
    for col in required_current:
        if col not in X.columns:
            valid_mask[:] = False
        else:
            valid_mask &= np.isfinite(X[col].to_numpy(dtype=float))

    status = np.where(valid_mask, "ok", "unavailable")
    prob = np.full(len(X), np.nan, dtype=float)
    pred_cross = np.full(len(X), -1, dtype=int)
    pred_ttf = np.full(len(X), np.nan, dtype=float)

    if np.any(valid_mask):
        X_valid = X.loc[valid_mask]
        p_valid = classifier.predict_proba(X_valid)[:, 1]
        c_valid = (p_valid >= threshold).astype(int)
        prob[valid_mask] = p_valid
        pred_cross[valid_mask] = c_valid

        trig_idx = np.flatnonzero(valid_mask)[c_valid == 1]
        if len(trig_idx) > 0:
            raw_ttf = regressor.predict(X.iloc[trig_idx])
            pred_ttf[trig_idx] = clip_ttf_predictions(raw_ttf, clip_min, clip_max)

    return pd.DataFrame(
        {
            "status": status,
            "prob_cross": prob,
            "pred_cross": pred_cross,
            "pred_ttf_minutes": pred_ttf,
        },
        index=X.index,
    )


def _load_candidates(cand_dir: Path, prefix: str) -> List[Dict[str, Any]]:
    items = []
    for meta_path in sorted(cand_dir.glob(f"{prefix}*_metadata.json")):
        with open(meta_path, "r", encoding="utf-8") as f:
            meta = json.load(f)
        model_path = meta_path.with_name(meta_path.name.replace("_metadata.json", ".joblib"))
        pipe = joblib.load(model_path)
        items.append({"meta": meta, "pipeline": pipe})
    return items


def _ttf_bucket(ttf: float) -> str:
    if ttf <= 30.0:
        return "(0, 30] min"
    if ttf <= 60.0:
        return "(30, 60] min"
    if ttf <= 90.0:
        return "(60, 90] min"
    return "(90, 120] min"


def run_evaluation(config_path: str | Path = "ml/configs/training_config.yaml") -> Dict[str, Any]:
    """Run full Phase 4 evaluation on validation and test partitions."""
    cfg = load_training_config(config_path)
    cand_dir = Path(cfg["paths"]["candidate_models_dir"])
    sel_dir = Path(cfg["paths"]["selected_models_dir"])
    eval_dir = Path(cfg["paths"]["eval_output_dir"])
    plots_dir = Path(cfg["paths"]["plots_dir"])
    eval_dir.mkdir(parents=True, exist_ok=True)
    plots_dir.mkdir(parents=True, exist_ok=True)

    clip_min = float(cfg["ttf_clip_min_minutes"])
    clip_max = float(cfg["ttf_clip_max_minutes"])

    # Load datasets
    _tr_cls, va_cls, te_cls, feat_cols = load_partition_datasets(cfg, "classification")
    _tr_reg, va_reg, te_reg, _ = load_partition_datasets(cfg, "regression")

    # Load selected models
    sel_cls = joblib.load(sel_dir / "classifier.joblib")
    with open(sel_dir / "classifier_metadata.json", "r", encoding="utf-8") as f:
        sel_cls_meta = json.load(f)
    sel_thr = float(sel_cls_meta["selected_threshold"])

    sel_reg = joblib.load(sel_dir / "regressor.joblib")
    with open(sel_dir / "regressor_metadata.json", "r", encoding="utf-8") as f:
        sel_reg_meta = json.load(f)

    # 1. Candidate Classification Comparison (Val & Test)
    cls_candidates = _load_candidates(cand_dir, "cls_")
    cls_comp_rows: List[Dict[str, Any]] = []
    val_probs_by_model: Dict[str, np.ndarray] = {}

    for item in cls_candidates:
        meta = item["meta"]
        pipe = item["pipeline"]
        name = meta["model_name"]
        thr = float(meta["selected_threshold"])

        for part_name, df in [("validation", va_cls), ("test", te_cls)]:
            X_p = df[feat_cols]
            y_p = df["will_cross_within_120min"].to_numpy(dtype=int)
            y_prob = pipe.predict_proba(X_p)[:, 1]
            if part_name == "validation":
                val_probs_by_model[name] = y_prob

            # Tuned threshold
            y_pred_tun = (y_prob >= thr).astype(int)
            m_tun = compute_classification_metrics(y_p, y_prob, y_pred_tun)
            cls_comp_rows.append(
                {
                    "partition": part_name,
                    "model_name": name,
                    "threshold_type": "tuned",
                    "threshold": thr,
                    "is_selected": name == sel_cls_meta["model_name"],
                    **m_tun,
                }
            )
            # Default 0.50 threshold
            y_pred_def = (y_prob >= 0.50).astype(int)
            m_def = compute_classification_metrics(y_p, y_prob, y_pred_def)
            cls_comp_rows.append(
                {
                    "partition": part_name,
                    "model_name": name,
                    "threshold_type": "default_0.50",
                    "threshold": 0.50,
                    "is_selected": name == sel_cls_meta["model_name"],
                    **m_def,
                }
            )

    cls_comp_df = pd.DataFrame(cls_comp_rows)
    cls_comp_df.to_csv(eval_dir / "classification_comparison.csv", index=False)

    # 2. Candidate Regression Comparison (Val & Test)
    reg_candidates = _load_candidates(cand_dir, "reg_")
    reg_comp_rows: List[Dict[str, Any]] = []
    for item in reg_candidates:
        meta = item["meta"]
        pipe = item["pipeline"]
        name = meta["model_name"]
        for part_name, df in [("validation", va_reg), ("test", te_reg)]:
            X_p = df[feat_cols]
            y_p = df["ttf_minutes"].to_numpy(dtype=float)
            preds = clip_ttf_predictions(pipe.predict(X_p), clip_min, clip_max)
            m = compute_regression_metrics(y_p, preds)
            reg_comp_rows.append(
                {
                    "partition": part_name,
                    "model_name": name,
                    "is_selected": name == sel_reg_meta["model_name"],
                    **m,
                }
            )
    reg_comp_df = pd.DataFrame(reg_comp_rows)
    reg_comp_df.to_csv(eval_dir / "regression_comparison.csv", index=False)

    # 3. Two-Stage, Per-Node, Event-Level, and TTF-Range Evaluation (Selected Models)
    two_stage_summary: Dict[str, Any] = {}
    node_rows: List[Dict[str, Any]] = []
    event_rows: List[Dict[str, Any]] = []
    ttf_bucket_rows: List[Dict[str, Any]] = []

    part_dfs: Dict[str, pd.DataFrame] = {}
    for part_name, df_cls, df_reg in [
        ("validation", va_cls, va_reg),
        ("test", te_cls, te_reg),
    ]:
        ts_out = two_stage_predict(sel_cls, sel_reg, df_cls[feat_cols], sel_thr, clip_min, clip_max)
        merged = df_cls[["sample_id", "event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes"]].copy()
        merged["prob_cross"] = ts_out["prob_cross"].to_numpy()
        merged["pred_cross"] = ts_out["pred_cross"].to_numpy()
        merged["pred_ttf_two_stage"] = ts_out["pred_ttf_minutes"].to_numpy()
        merged["status"] = ts_out["status"].to_numpy()
        part_dfs[part_name] = merged

        # Standalone regression predictions on positive rows
        reg_preds_all = clip_ttf_predictions(sel_reg.predict(df_reg[feat_cols]), clip_min, clip_max)
        reg_eval = df_reg[["sample_id", "event_id", "node_id", "ttf_minutes"]].copy()
        reg_eval["pred_ttf_standalone"] = reg_preds_all
        reg_eval["ttf_bucket"] = reg_eval["ttf_minutes"].apply(_ttf_bucket)

        # Two-stage overall summary
        y_true_c = merged["will_cross_within_120min"].to_numpy(dtype=int)
        y_pred_c = merged["pred_cross"].to_numpy(dtype=int)
        y_prob_c = merged["prob_cross"].to_numpy(dtype=float)
        m_c = compute_classification_metrics(y_true_c, y_prob_c, y_pred_c)

        tp_mask = (y_true_c == 1) & (y_pred_c == 1)
        if np.any(tp_mask):
            m_tp_reg = compute_regression_metrics(
                merged.loc[tp_mask, "ttf_minutes"].to_numpy(dtype=float),
                merged.loc[tp_mask, "pred_ttf_two_stage"].to_numpy(dtype=float),
            )
        else:
            m_tp_reg = {"n_samples": 0, "mae_minutes": np.nan, "rmse_minutes": np.nan, "r2": np.nan}

        # Series (event, node) level warning coverage
        series_actual = merged.groupby(["event_id", "node_id"])["will_cross_within_120min"].max()
        series_pred = merged.groupby(["event_id", "node_id"])["pred_cross"].max()
        event_actual = merged.groupby("event_id")["will_cross_within_120min"].max()
        event_pred = merged.groupby("event_id")["pred_cross"].max()

        two_stage_summary[part_name] = {
            **m_c,
            "tp_ttf_mae_minutes": m_tp_reg["mae_minutes"],
            "tp_ttf_rmse_minutes": m_tp_reg["rmse_minutes"],
            "tp_ttf_r2": m_tp_reg["r2"],
            "unavailable_count": int((merged["status"] == "unavailable").sum()),
            "actual_crossing_series": int(series_actual.sum()),
            "warned_series": int(series_pred.sum()),
            "detected_crossing_series": int(((series_actual == 1) & (series_pred == 1)).sum()),
            "false_alarm_series": int(((series_actual == 0) & (series_pred == 1)).sum()),
            "actual_crossing_events": int(event_actual.sum()),
            "warned_events": int(event_pred.sum()),
            "detected_crossing_events": int(((event_actual == 1) & (event_pred == 1)).sum()),
            "false_alarm_events": int(((event_actual == 0) & (event_pred == 1)).sum()),
        }

        # Per-node evaluation
        for nid, g in merged.groupby("node_id"):
            mc_n = compute_classification_metrics(
                g["will_cross_within_120min"].to_numpy(dtype=int),
                g["prob_cross"].to_numpy(dtype=float),
                g["pred_cross"].to_numpy(dtype=int),
            )
            g_reg = reg_eval[reg_eval["node_id"] == nid]
            mr_n = compute_regression_metrics(
                g_reg["ttf_minutes"].to_numpy(dtype=float),
                g_reg["pred_ttf_standalone"].to_numpy(dtype=float),
            )
            tp_n = (g["will_cross_within_120min"] == 1) & (g["pred_cross"] == 1)
            tp_mae_n = (
                float(np.mean(np.abs(g.loc[tp_n, "pred_ttf_two_stage"] - g.loc[tp_n, "ttf_minutes"])))
                if tp_n.any()
                else np.nan
            )
            node_rows.append(
                {
                    "partition": part_name,
                    "node_id": int(nid),
                    **{f"cls_{k}": v for k, v in mc_n.items()},
                    **{f"reg_{k}": v for k, v in mr_n.items()},
                    "two_stage_tp_mae_min": tp_mae_n,
                }
            )

        # Event-level evaluation
        for eid, g in merged.groupby("event_id"):
            mc_e = compute_classification_metrics(
                g["will_cross_within_120min"].to_numpy(dtype=int),
                g["prob_cross"].to_numpy(dtype=float),
                g["pred_cross"].to_numpy(dtype=int),
            )
            g_reg = reg_eval[reg_eval["event_id"] == eid]
            if not g_reg.empty:
                mr_e = compute_regression_metrics(
                    g_reg["ttf_minutes"].to_numpy(dtype=float),
                    g_reg["pred_ttf_standalone"].to_numpy(dtype=float),
                )
            else:
                mr_e = {"n_samples": 0, "mae_minutes": np.nan, "rmse_minutes": np.nan, "bias_mean_error_min": np.nan}
            event_rows.append(
                {
                    "partition": part_name,
                    "event_id": str(eid),
                    "cls_n_samples": mc_e["n_samples"],
                    "cls_n_positives": mc_e["n_positives"],
                    "cls_tp": mc_e["tp"],
                    "cls_fp": mc_e["fp"],
                    "cls_fn": mc_e["fn"],
                    "cls_tn": mc_e["tn"],
                    "cls_precision": mc_e["precision"],
                    "cls_recall": mc_e["recall"],
                    "cls_f1": mc_e["f1"],
                    "cls_pr_auc": mc_e["pr_auc"],
                    "reg_n_samples": mr_e["n_samples"],
                    "reg_mae_minutes": mr_e["mae_minutes"],
                    "reg_rmse_minutes": mr_e["rmse_minutes"],
                    "reg_bias_mean_error_min": mr_e["bias_mean_error_min"],
                }
            )

        # TTF range breakdown
        for bucket in ["(0, 30] min", "(30, 60] min", "(60, 90] min", "(90, 120] min"]:
            gb = reg_eval[reg_eval["ttf_bucket"] == bucket]
            mb = compute_regression_metrics(
                gb["ttf_minutes"].to_numpy(dtype=float),
                gb["pred_ttf_standalone"].to_numpy(dtype=float),
            )
            ttf_bucket_rows.append({"partition": part_name, "ttf_range": bucket, **mb})

    node_df = pd.DataFrame(node_rows)
    event_df = pd.DataFrame(event_rows)
    ttf_bucket_df = pd.DataFrame(ttf_bucket_rows)

    node_df.to_csv(eval_dir / "node_level_evaluation.csv", index=False)
    event_df.to_csv(eval_dir / "event_level_evaluation.csv", index=False)
    ttf_bucket_df.to_csv(eval_dir / "regression_by_ttf_range.csv", index=False)

    # Event-weighted summary
    event_weighted: Dict[str, Any] = {}
    for part_name in ["validation", "test"]:
        sub = event_df[event_df["partition"] == part_name]
        pos_sub = sub[sub["cls_n_positives"] > 0]
        event_weighted[part_name] = {
            "total_events": int(len(sub)),
            "positive_events": int(len(pos_sub)),
            "mean_event_recall_on_pos_events": float(pos_sub["cls_recall"].mean()) if not pos_sub.empty else np.nan,
            "mean_event_precision_on_pos_events": float(pos_sub["cls_precision"].mean()) if not pos_sub.empty else np.nan,
            "mean_event_pr_auc_on_pos_events": float(pos_sub["cls_pr_auc"].mean()) if not pos_sub.empty else np.nan,
            "mean_event_fp_on_neg_events": float(sub[sub["cls_n_positives"] == 0]["cls_fp"].mean()),
            "mean_event_reg_mae_min": float(pos_sub["reg_mae_minutes"].mean()) if not pos_sub.empty else np.nan,
        }

    with open(eval_dir / "two_stage_and_event_summary.json", "w", encoding="utf-8") as f:
        json.dump({"two_stage": two_stage_summary, "event_weighted": event_weighted}, f, indent=2)

    # 4. Generate Plots
    _generate_plots(
        plots_dir=plots_dir,
        cls_candidates=cls_candidates,
        sel_cls=sel_cls,
        sel_cls_name=sel_cls_meta["model_name"],
        sel_thr=sel_thr,
        sel_reg=sel_reg,
        sel_reg_name=sel_reg_meta["model_name"],
        va_cls=va_cls,
        te_cls=te_cls,
        va_reg=va_reg,
        te_reg=te_reg,
        feat_cols=feat_cols,
        node_df=node_df,
        event_df=event_df,
        clip_min=clip_min,
        clip_max=clip_max,
    )

    print("Evaluation complete. Saved CSVs, JSON summary, and plots to", eval_dir)
    return {"two_stage": two_stage_summary, "event_weighted": event_weighted}


def _generate_plots(
    plots_dir: Path,
    cls_candidates: List[Dict[str, Any]],
    sel_cls: Any,
    sel_cls_name: str,
    sel_thr: float,
    sel_reg: Any,
    sel_reg_name: str,
    va_cls: pd.DataFrame,
    te_cls: pd.DataFrame,
    va_reg: pd.DataFrame,
    te_reg: pd.DataFrame,
    feat_cols: List[str],
    node_df: pd.DataFrame,
    event_df: pd.DataFrame,
    clip_min: float,
    clip_max: float,
) -> None:
    # 1. Confusion Matrices (Val & Test)
    fig, axes = plt.subplots(1, 2, figsize=(10, 4.2))
    for ax, (pname, df) in zip(axes, [("Validation", va_cls), ("Test", te_cls)]):
        y_t = df["will_cross_within_120min"].to_numpy(dtype=int)
        y_p = (sel_cls.predict_proba(df[feat_cols])[:, 1] >= sel_thr).astype(int)
        cm = confusion_matrix(y_t, y_p, labels=[0, 1])
        disp = ConfusionMatrixDisplay(confusion_matrix=cm, display_labels=["No Cross", "Cross <=120m"])
        disp.plot(ax=ax, cmap="Blues", colorbar=False)
        ax.set_title(f"{sel_cls_name} ({pname}, thr={sel_thr:.2f})")
    fig.tight_layout()
    fig.savefig(plots_dir / "01_confusion_matrices.png", dpi=150)
    plt.close(fig)

    # 2. Precision-Recall Curves
    fig, ax = plt.subplots(figsize=(7.5, 5.5))
    y_val = va_cls["will_cross_within_120min"].to_numpy(dtype=int)
    for item in cls_candidates:
        name = item["meta"]["model_name"]
        if name == "dummy_prior":
            continue
        prob = item["pipeline"].predict_proba(va_cls[feat_cols])[:, 1]
        PrecisionRecallDisplay.from_predictions(y_val, prob, name=f"Val: {name}", ax=ax)
    y_test = te_cls["will_cross_within_120min"].to_numpy(dtype=int)
    prob_test = sel_cls.predict_proba(te_cls[feat_cols])[:, 1]
    PrecisionRecallDisplay.from_predictions(
        y_test,
        prob_test,
        name=f"Test (Selected): {sel_cls_name}",
        ax=ax,
        curve_kwargs={"linestyle": "--", "linewidth": 2},
    )
    ax.set_title("Precision-Recall Curves (Validation Candidates & Selected Test)")
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "02_precision_recall_curves.png", dpi=150)
    plt.close(fig)

    # 3. ROC Curves
    fig, ax = plt.subplots(figsize=(7.5, 5.5))
    for item in cls_candidates:
        name = item["meta"]["model_name"]
        if name == "dummy_prior":
            continue
        prob = item["pipeline"].predict_proba(va_cls[feat_cols])[:, 1]
        RocCurveDisplay.from_predictions(y_val, prob, name=f"Val: {name}", ax=ax)
    RocCurveDisplay.from_predictions(
        y_test,
        prob_test,
        name=f"Test (Selected): {sel_cls_name}",
        ax=ax,
        curve_kwargs={"linestyle": "--", "linewidth": 2},
    )
    ax.set_title("ROC Curves (Validation Candidates & Selected Test)")
    ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "03_roc_curves.png", dpi=150)
    plt.close(fig)

    # 4. Regression Predicted vs Actual
    fig, axes = plt.subplots(1, 2, figsize=(11, 4.8))
    for ax, (pname, df) in zip(axes, [("Validation", va_reg), ("Test", te_reg)]):
        y_t = df["ttf_minutes"].to_numpy(dtype=float)
        y_p = clip_ttf_predictions(sel_reg.predict(df[feat_cols]), clip_min, clip_max)
        ax.scatter(y_t, y_p, alpha=0.45, s=18, edgecolor="none")
        ax.plot([5, 120], [5, 120], "r--", linewidth=1.5, label="Ideal (y=x)")
        ax.set_xlabel("Actual TTF (minutes)")
        ax.set_ylabel("Predicted TTF (minutes)")
        ax.set_title(f"{sel_reg_name} — {pname}")
        ax.set_xlim(0, 125)
        ax.set_ylim(0, 125)
        ax.grid(alpha=0.3)
        ax.legend()
    fig.tight_layout()
    fig.savefig(plots_dir / "04_regression_pred_vs_actual.png", dpi=150)
    plt.close(fig)

    # 5. Regression Residuals
    fig, axes = plt.subplots(1, 2, figsize=(11, 4.8))
    for ax, (pname, df) in zip(axes, [("Validation", va_reg), ("Test", te_reg)]):
        y_t = df["ttf_minutes"].to_numpy(dtype=float)
        y_p = clip_ttf_predictions(sel_reg.predict(df[feat_cols]), clip_min, clip_max)
        res = y_p - y_t
        ax.scatter(y_t, res, alpha=0.45, s=18, edgecolor="none")
        ax.axhline(0.0, color="red", linestyle="--", linewidth=1.5)
        ax.set_xlabel("Actual TTF (minutes)")
        ax.set_ylabel("Residual (Predicted - Actual, min)")
        ax.set_title(f"Residuals vs Actual TTF — {pname}")
        ax.grid(alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "05_regression_residuals.png", dpi=150)
    plt.close(fig)

    # 6. Per-Node Performance
    fig, axes = plt.subplots(1, 2, figsize=(11, 4.5))
    for part, offset, color in [("validation", -0.18, "#2b6cb0"), ("test", 0.18, "#dd6b20")]:
        sub = node_df[node_df["partition"] == part].sort_values("node_id")
        x = np.arange(len(sub))
        axes[0].bar(x + offset, sub["cls_pr_auc"], width=0.35, label=part.capitalize(), color=color)
        axes[1].bar(x + offset, sub["reg_mae_minutes"], width=0.35, label=part.capitalize(), color=color)
        axes[0].set_xticks(x)
        axes[0].set_xticklabels([f"Node {n}" for n in sub["node_id"]])
        axes[1].set_xticks(x)
        axes[1].set_xticklabels([f"Node {n}" for n in sub["node_id"]])
    axes[0].set_ylabel("Classification PR-AUC")
    axes[0].set_title("Per-Node Classification PR-AUC")
    axes[0].grid(axis="y", alpha=0.3)
    axes[0].legend()
    axes[1].set_ylabel("Standalone Regression MAE (min)")
    axes[1].set_title("Per-Node Regression MAE")
    axes[1].grid(axis="y", alpha=0.3)
    axes[1].legend()
    fig.tight_layout()
    fig.savefig(plots_dir / "06_per_node_performance.png", dpi=150)
    plt.close(fig)

    # 7. Event-Level Performance (Positive Crossing Events)
    pos_ev = event_df[event_df["cls_n_positives"] > 0].copy()
    fig, axes = plt.subplots(1, 2, figsize=(12, 4.8))
    labels = [f"{r['partition'][0].upper()}:{r['event_id']}" for _, r in pos_ev.iterrows()]
    x = np.arange(len(pos_ev))
    colors = ["#2b6cb0" if p == "validation" else "#dd6b20" for p in pos_ev["partition"]]
    axes[0].bar(x, pos_ev["cls_recall"], color=colors)
    axes[0].set_xticks(x)
    axes[0].set_xticklabels(labels, rotation=45, ha="right", fontsize=8)
    axes[0].set_ylabel("Event Recall")
    axes[0].set_title("Event-Level Recall (Positive Events)")
    axes[0].set_ylim(0, 1.05)
    axes[0].grid(axis="y", alpha=0.3)

    axes[1].bar(x, pos_ev["reg_mae_minutes"], color=colors)
    axes[1].set_xticks(x)
    axes[1].set_xticklabels(labels, rotation=45, ha="right", fontsize=8)
    axes[1].set_ylabel("Event Regression MAE (min)")
    axes[1].set_title("Event-Level TTF MAE (Positive Events)")
    axes[1].grid(axis="y", alpha=0.3)
    fig.tight_layout()
    fig.savefig(plots_dir / "07_event_level_performance.png", dpi=150)
    plt.close(fig)


if __name__ == "__main__":
    summary = run_evaluation()
    print(json.dumps(summary, indent=2))
