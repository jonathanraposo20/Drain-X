"""Validation-only early-warning and event-node evaluation utilities for Phase 5.5."""

from __future__ import annotations

from typing import Any, Dict, List, Tuple

import numpy as np
import pandas as pd


def evaluate_early_warning(
    df: pd.DataFrame,
    pred_col: str = "pred_warn",
    horizon_minutes: float = 120.0,
) -> Tuple[Dict[str, Any], pd.DataFrame]:
    """Compute event-node early-warning metrics strictly within valid pre-crossing horizon.

    Rules enforced:
    - Excludes predictions made at or after actual_crossing_time.
    - Excludes predictions made > `horizon_minutes` before crossing from valid horizon warnings.
    - Counts each crossing (event_id, node_id) series at most once.
    """
    required = {"event_id", "node_id", "elapsed_minutes", "will_cross_within_120min", "ttf_minutes", pred_col}
    missing = required - set(df.columns)
    if missing:
        raise ValueError(f"Missing required columns: {sorted(missing)}")

    df_sorted = df.sort_values(["event_id", "node_id", "elapsed_minutes"]).copy()
    series_rows: List[Dict[str, Any]] = []

    for (eid, nid), g in df_sorted.groupby(["event_id", "node_id"], sort=True):
        is_crossing = int(g["will_cross_within_120min"].max())
        warn_mask = g[pred_col].to_numpy(dtype=int) == 1
        elapsed = g["elapsed_minutes"].to_numpy(dtype=float)

        if is_crossing == 1:
            pos_g = g[g["will_cross_within_120min"] == 1]
            crossing_time = float((pos_g["elapsed_minutes"] + pos_g["ttf_minutes"]).iloc[0])

            # Exclude post-crossing and >120m pre-horizon predictions for valid horizon warnings
            time_to_cross = crossing_time - elapsed
            valid_horizon_mask = (time_to_cross > 0.0) & (time_to_cross <= horizon_minutes)
            valid_warn_mask = warn_mask & valid_horizon_mask

            # Pre-crossing (even >120m) tracked separately as early_pre_horizon_warns
            pre_horizon_warn_mask = warn_mask & (time_to_cross > horizon_minutes)

            detected = int(valid_warn_mask.any())
            n_valid_warns = int(valid_warn_mask.sum())
            n_pre_horizon_warns = int(pre_horizon_warn_mask.sum())
            if detected:
                first_warn_time = float(elapsed[valid_warn_mask].min())
                lead_time = crossing_time - first_warn_time
            else:
                first_warn_time = np.nan
                lead_time = np.nan

            series_rows.append({
                "event_id": str(eid),
                "node_id": int(nid),
                "is_crossing_series": 1,
                "actual_crossing_time_min": crossing_time,
                "detected_in_horizon": detected,
                "first_valid_warning_time_min": first_warn_time,
                "lead_time_min": lead_time,
                "n_valid_warn_obs": n_valid_warns,
                "n_pre_horizon_warn_obs": n_pre_horizon_warns,
                "useful_15m": int(detected and lead_time >= 15.0),
                "useful_30m": int(detected and lead_time >= 30.0),
                "useful_60m": int(detected and lead_time >= 60.0),
                "useful_90m": int(detected and lead_time >= 90.0),
                "false_alarm_series": 0,
                "n_false_warn_obs": n_pre_horizon_warns,
            })
        else:
            n_fa_obs = int(warn_mask.sum())
            fa_series = int(n_fa_obs > 0)
            series_rows.append({
                "event_id": str(eid),
                "node_id": int(nid),
                "is_crossing_series": 0,
                "actual_crossing_time_min": np.nan,
                "detected_in_horizon": 0,
                "first_valid_warning_time_min": float(elapsed[warn_mask].min()) if fa_series else np.nan,
                "lead_time_min": np.nan,
                "n_valid_warn_obs": 0,
                "n_pre_horizon_warn_obs": n_fa_obs,
                "useful_15m": 0,
                "useful_30m": 0,
                "useful_60m": 0,
                "useful_90m": 0,
                "false_alarm_series": fa_series,
                "n_false_warn_obs": n_fa_obs,
            })

    s_df = pd.DataFrame(series_rows)
    cross = s_df[s_df["is_crossing_series"] == 1]
    non_cross = s_df[s_df["is_crossing_series"] == 0]
    n_cross = len(cross)
    n_nc = len(non_cross)
    det_lt = cross.loc[cross["detected_in_horizon"] == 1, "lead_time_min"].dropna()

    summary = {
        "n_crossing_series": int(n_cross),
        "n_detected_series": int(cross["detected_in_horizon"].sum()),
        "n_missed_series": int(n_cross - cross["detected_in_horizon"].sum()),
        "event_node_detection_rate": float(cross["detected_in_horizon"].mean()) if n_cross > 0 else np.nan,
        "useful_15m_count": int(cross["useful_15m"].sum()),
        "useful_15m_rate": float(cross["useful_15m"].mean()) if n_cross > 0 else np.nan,
        "useful_30m_count": int(cross["useful_30m"].sum()),
        "useful_30m_rate": float(cross["useful_30m"].mean()) if n_cross > 0 else np.nan,
        "useful_60m_count": int(cross["useful_60m"].sum()),
        "useful_60m_rate": float(cross["useful_60m"].mean()) if n_cross > 0 else np.nan,
        "useful_90m_count": int(cross["useful_90m"].sum()),
        "useful_90m_rate": float(cross["useful_90m"].mean()) if n_cross > 0 else np.nan,
        "pct_lt_15m_of_crossing": float((n_cross - cross["useful_15m"].sum()) / n_cross) if n_cross > 0 else np.nan,
        "pct_lt_30m_of_crossing": float((n_cross - cross["useful_30m"].sum()) / n_cross) if n_cross > 0 else np.nan,
        "pct_lt_60m_of_crossing": float((n_cross - cross["useful_60m"].sum()) / n_cross) if n_cross > 0 else np.nan,
        "pct_lt_90m_of_crossing": float((n_cross - cross["useful_90m"].sum()) / n_cross) if n_cross > 0 else np.nan,
        "lead_time_min_min": float(det_lt.min()) if len(det_lt) > 0 else np.nan,
        "lead_time_median_min": float(det_lt.median()) if len(det_lt) > 0 else np.nan,
        "lead_time_mean_min": float(det_lt.mean()) if len(det_lt) > 0 else np.nan,
        "lead_time_max_min": float(det_lt.max()) if len(det_lt) > 0 else np.nan,
        "n_non_crossing_series": int(n_nc),
        "n_false_alarm_series": int(non_cross["false_alarm_series"].sum()),
        "false_alarm_series_rate": float(non_cross["false_alarm_series"].mean()) if n_nc > 0 else np.nan,
        "total_valid_warn_obs": int(cross["n_valid_warn_obs"].sum()),
        "total_false_warn_obs": int(s_df["n_false_warn_obs"].sum()),
    }
    return summary, s_df
