"""Phase 6 verification tests for locked test integrity, frozen config, and evaluation outputs."""

from __future__ import annotations

import json
from pathlib import Path

import joblib
import numpy as np
import pandas as pd

from ml.src.model_comparison import clip_ttf_predictions
from ml.src.temporal_persistence import apply_temporal_persistence
from ml.src.validation_early_warning import evaluate_early_warning


ROOT = Path("c:/Drain-X")
OUT_DIR = ROOT / "evaluation" / "phase_6"


def test_frozen_config_and_feature_schema_exact() -> None:
    cfg = json.loads((ROOT / "ml/models/phase_5_5/selected/inference_config.json").read_text(encoding="utf-8"))
    assert cfg["selected_classifier"] == "rf_d8_l10"
    assert cfg["selected_regressor"] == "hist_gb_log1p_target"
    assert abs(float(cfg["selected_threshold"]) - 0.30) < 1e-9
    assert int(cfg["temporal_persistence"]["min_consecutive"]) == 1
    assert cfg["node_policy"]["advisory_only"] == [6]
    assert cfg["node_policy"]["eligible_normal"] == [2, 9, 10, 11]

    feat_dict = pd.read_csv(ROOT / "evaluation/phase_3/feature_dictionary.csv")["feature"].tolist()
    assert len(feat_dict) == 38
    assert cfg["feature_schema"] == feat_dict

    cls_pipe = joblib.load(ROOT / "ml/models/phase_5_5/selected/classifier.joblib")
    reg_pipe = joblib.load(ROOT / "ml/models/phase_5_5/selected/regressor.joblib")
    assert list(cls_pipe.feature_names_in_) == feat_dict
    assert list(reg_pipe.feature_names_in_) == feat_dict


def test_phase4_baseline_threshold_and_k1_persistence() -> None:
    p4_meta = json.loads((ROOT / "ml/models/selected/classifier_metadata.json").read_text(encoding="utf-8"))
    assert abs(float(p4_meta["selected_threshold"]) - 0.15) < 1e-9

    df = pd.DataFrame({
        "event_id": ["e1", "e1"],
        "node_id": [2, 2],
        "elapsed_minutes": [0.0, 5.0],
        "prob_cross": [0.29, 0.30],
    })
    out = apply_temporal_persistence(df, prob_col="prob_cross", threshold=0.30, min_consecutive=1)
    assert out.tolist() == [0, 1]


def test_early_warning_lead_time_sign_and_horizon_rules() -> None:
    # Crossing at t=150.0.
    # t=10.0 (140m early, outside 120m horizon) -> excluded from valid horizon warning!
    # t=120.0 (30m early, inside 120m horizon) -> valid first warning!
    # t=155.0 (5m after crossing) -> excluded!
    df = pd.DataFrame({
        "event_id": ["e1", "e1", "e1", "e2", "e2"],
        "node_id": [2, 2, 2, 2, 2],
        "elapsed_minutes": [10.0, 120.0, 155.0, 10.0, 15.0],
        "will_cross_within_120min": [0, 1, 0, 0, 0],
        "ttf_minutes": [np.nan, 30.0, np.nan, np.nan, np.nan],
        "pred_warn": [1, 1, 1, 0, 1],
    })
    summary, s_df = evaluate_early_warning(df, pred_col="pred_warn", horizon_minutes=120.0)
    c_row = s_df[s_df["is_crossing_series"] == 1].iloc[0]
    nc_row = s_df[s_df["is_crossing_series"] == 0].iloc[0]
    assert c_row["detected_in_horizon"] == 1
    assert c_row["lead_time_min"] == 30.0
    assert c_row["n_valid_warn_obs"] == 1  # only t=120; t=10 is outside horizon, t=155 is post-crossing
    assert c_row["n_pre_horizon_warn_obs"] == 1  # t=10 (outside horizon)
    assert nc_row["false_alarm_series"] == 1


def test_phase6_outputs_hashes_and_node6_advisory() -> None:
    hash_df = pd.read_csv(OUT_DIR / "artifact_hashes_before_after.csv")
    assert len(hash_df) == 7
    assert bool(hash_df["hashes_match"].all())

    node_df = pd.read_csv(OUT_DIR / "per_node_reliability.csv")
    n6 = node_df[node_df["node_id"] == 6].iloc[0]
    assert n6["evaluation_status"] == "advisory_only"

    reg_df = pd.read_csv(OUT_DIR / "regression_test_metrics.csv")
    assert len(reg_df) == 2

    # Verify regressor clipping [5, 120]
    raw = np.array([1.0, 5.0, 42.0, 120.0, 190.0])
    clipped = clip_ttf_predictions(raw, 5.0, 120.0)
    assert np.all((clipped >= 5.0) & (clipped <= 120.0))
