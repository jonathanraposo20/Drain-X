"""Unit tests for ml/src/dataset_validation.py."""

import numpy as np
import pandas as pd

from ml.src.dataset_validation import validate_phase3_datasets


def _make_valid_df(event_id: str, node_id: int) -> pd.DataFrame:
    return pd.DataFrame(
        {
            "sample_id": [f"{event_id}_n{node_id}_t{i}" for i in range(3)],
            "event_id": [event_id] * 3,
            "node_id": [node_id] * 3,
            "timestep_idx": [0, 1, 2],
            "elapsed_minutes": [0.0, 5.0, 10.0],
            "water_level_m": [90.0, 90.5, 91.0],
            "invert_elevation_m": [90.0] * 3,
            "surface_elevation_m": [92.0] * 3,
            "node_depth_m": [2.0] * 3,
            "freeboard_m": [2.0, 1.5, 1.0],
            "fill_ratio": [0.0, 0.25, 0.50],
            "rain_inc_mm": [1.0, 1.0, 1.0],
            "rain_intensity_mm_hr": [12.0, 12.0, 12.0],
            "rain_cum_15m_mm": [np.nan, np.nan, 3.0],
            "rain_cum_30m_mm": [np.nan, np.nan, np.nan],
            "rain_cum_60m_mm": [np.nan, np.nan, np.nan],
            "rain_cum_120m_mm": [np.nan, np.nan, np.nan],
            "will_cross_within_120min": [0.0, 1.0, 1.0],
            "ttf_minutes": [np.nan, 15.0, 10.0],
        }
    )


def test_dataset_validation_passes_on_clean_data() -> None:
    parts = {
        "train": _make_valid_df("event_1", 2),
        "validation": _make_valid_df("event_2", 2),
        "test": _make_valid_df("event_3", 2),
    }
    checks = validate_phase3_datasets(parts, valid_node_ids=[2, 6, 9, 10, 11])
    assert all(c.passed for c in checks), [c for c in checks if not c.passed]


def test_dataset_validation_catches_leakage_and_bad_ttf() -> None:
    bad_val = _make_valid_df("event_1", 2)  # overlaps with train!
    bad_val.loc[0, "ttf_minutes"] = 130.0  # > 120 and non-null for negative!
    parts = {
        "train": _make_valid_df("event_1", 2),
        "validation": bad_val,
        "test": _make_valid_df("event_3", 2),
    }
    checks = {c.check_name: c for c in validate_phase3_datasets(parts, valid_node_ids=[2])}
    assert not checks["zero_event_overlap_across_partitions"].passed
    assert not checks["valid_ttf_regression_targets"].passed
    assert not checks["no_duplicate_sample_ids"].passed
