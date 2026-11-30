"""Causal temporal persistence filter for DRAIN-X flood warnings.

Requires `min_consecutive` consecutive eligible observations exceeding `threshold`
within the same (event_id, node_id) series without missing-timestep gaps or NaNs.
"""

from __future__ import annotations

import numpy as np
import pandas as pd


def apply_temporal_persistence(
    df: pd.DataFrame,
    prob_col: str = "prob_cross",
    threshold: float = 0.15,
    min_consecutive: int = 1,
    timestep_minutes: float = 5.0,
    gap_tolerance_minutes: float = 0.5,
) -> pd.Series:
    """Apply causal, gap-safe temporal persistence per (event_id, node_id).

    Rules:
    - Only uses observations at or before the current timestamp (no lookahead, no backdating).
    - Resets consecutive counter at every new event_id or node_id.
    - Resets consecutive counter on NaN/non-finite probability or NaN elapsed_minutes.
    - Resets consecutive counter if time delta from previous observation != timestep_minutes.
    - Returns a boolean/int Series aligned with `df.index` (1 = warning triggered, 0 = no warning).
    """
    if min_consecutive < 1:
        raise ValueError(f"min_consecutive must be >= 1, got {min_consecutive}")

    required = {"event_id", "node_id", "elapsed_minutes", prob_col}
    missing = required - set(df.columns)
    if missing:
        raise ValueError(f"Missing required columns for temporal persistence: {sorted(missing)}")

    work = df[["event_id", "node_id", "elapsed_minutes", prob_col]].copy()
    work["_orig_idx"] = np.arange(len(work))
    work = work.sort_values(["event_id", "node_id", "elapsed_minutes", "_orig_idx"], kind="mergesort")

    preds = np.zeros(len(work), dtype=int)
    prev_event = None
    prev_node = None
    prev_time = np.nan
    streak = 0

    events = work["event_id"].to_numpy()
    nodes = work["node_id"].to_numpy()
    times = work["elapsed_minutes"].to_numpy(dtype=float)
    probs = work[prob_col].to_numpy(dtype=float)

    for i in range(len(work)):
        ev = events[i]
        nd = nodes[i]
        t = times[i]
        p = probs[i]

        # Reset state between events or nodes
        if ev != prev_event or nd != prev_node:
            streak = 0
            prev_time = np.nan
            prev_event = ev
            prev_node = nd

        # Safe handling of missing timestamps or missing predictions
        if not np.isfinite(t) or not np.isfinite(p):
            streak = 0
            prev_time = np.nan
            preds[i] = 0
            continue

        # Reset streak if there is a missing-timestep gap (non-contiguous sampling)
        if np.isfinite(prev_time):
            dt = t - prev_time
            if dt <= 0 or abs(dt - timestep_minutes) > gap_tolerance_minutes:
                streak = 0

        prev_time = t

        if p >= threshold:
            streak += 1
        else:
            streak = 0

        preds[i] = 1 if streak >= min_consecutive else 0

    out = pd.Series(preds, index=work.index, name="pred_warn")
    return out.reindex(df.index)
