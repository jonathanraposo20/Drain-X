"""Unit tests for Phase 5.5 causal temporal persistence and early-warning rules."""

from __future__ import annotations

import numpy as np
import pandas as pd

from ml.src.temporal_persistence import apply_temporal_persistence
from ml.src.validation_early_warning import evaluate_early_warning


def test_persistence_resets_between_events_and_nodes() -> None:
    df = pd.DataFrame({
        "event_id": ["e1", "e1", "e2", "e2", "e2"],
        "node_id": [2, 2, 2, 9, 9],
        "elapsed_minutes": [0.0, 5.0, 0.0, 0.0, 5.0],
        "prob_cross": [0.5, 0.5, 0.5, 0.5, 0.5],
    })
    out = apply_temporal_persistence(df, prob_col="prob_cross", threshold=0.2, min_consecutive=2)
    # e1/2: step0=0, step1=1; e2/2: reset -> 0; e2/9: reset -> step0=0, step1=1
    assert out.tolist() == [0, 1, 0, 0, 1]


def test_persistence_handles_missing_timestamps_and_gaps_safely() -> None:
    df = pd.DataFrame({
        "event_id": ["e1"] * 5,
        "node_id": [2] * 5,
        "elapsed_minutes": [0.0, 5.0, np.nan, 20.0, 25.0],
        "prob_cross": [0.5, 0.5, 0.5, 0.5, 0.5],
    })
    out = apply_temporal_persistence(df, prob_col="prob_cross", threshold=0.2, min_consecutive=2)
    # 0->0, 5->1, nan->0 (reset), 20->0 (reset), 25->1
    assert out.tolist() == [0, 1, 0, 0, 1]


def test_warnings_never_backdated_and_post_crossing_excluded() -> None:
    # Crossing at t=100.0; row at t=105.0 is post-crossing and must be excluded;
    # row at t=85.0 triggers warning -> first_valid_warning_time_min must be 85.0 (not backdated to 80.0).
    df = pd.DataFrame({
        "event_id": ["e1"] * 4,
        "node_id": [2] * 4,
        "elapsed_minutes": [80.0, 85.0, 95.0, 105.0],
        "will_cross_within_120min": [1, 1, 1, 0],
        "ttf_minutes": [20.0, 15.0, 5.0, np.nan],
        "pred_warn": [0, 1, 1, 1],
    })
    summary, s_df = evaluate_early_warning(df, pred_col="pred_warn", horizon_minutes=120.0)
    assert summary["n_detected_series"] == 1
    assert s_df.loc[0, "first_valid_warning_time_min"] == 85.0
    assert s_df.loc[0, "lead_time_min"] == 15.0
    assert s_df.loc[0, "n_valid_warn_obs"] == 2
