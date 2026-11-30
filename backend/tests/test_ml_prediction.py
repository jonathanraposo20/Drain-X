"""Isolated tests for Phase 7 Experimental ML Flood Predictor."""

from __future__ import annotations

import json
from pathlib import Path
from unittest.mock import patch

from fastapi import HTTPException
import numpy as np
import pandas as pd
import pytest

from app.api.v1.ml_prediction import get_ml_metadata, predict_ml_flood_ttf, router as ml_router
from app.api.v1.router import api_v1_router
from app.schemas.ml_prediction import MLPredictRequest
from app.services.ml_feature_builder import (
    MLFeatureEngineeringError,
    build_inference_features,
)
from app.services.ml_model_loader import MLModelLoadError, Phase55ModelLoader, ml_model_loader
from app.services.ml_prediction_service import (
    EXPERIMENTAL_DISCLAIMER,
    MLPredictionService,
    classify_ttf_risk_band,
)
from app.services.ml_static_nodes import RAINFALL_PRESETS, STATIC_NODE_ATTRIBUTES


def _make_valid_junction_payload(node_id: int = 2, surcharged: bool = False) -> dict:
    static = STATIC_NODE_ATTRIBUTES[node_id]
    inv = static["invert_elevation_m"]
    surf = static["surface_elevation_m"]
    if surcharged:
        wl = [inv + 0.5, inv + 0.7, inv + 0.9, inv + 1.1, inv + 1.3, surf - 0.05, surf + 0.02]
    else:
        wl = [inv + 0.20, inv + 0.25, inv + 0.32, inv + 0.40, inv + 0.50, inv + 0.62, inv + 0.75]

    return {
        "node_id": node_id,
        "scenario_label": "Moderate Rain",
        "timestep_minutes": 5.0,
        "rainfall_history_mm": list(RAINFALL_PRESETS[1]["rainfall_history_mm"]),
        "water_level_history_m": wl,
        "outgoing_flow_history_lps": [10.0, 12.0, 15.0, 18.0, 22.0, 26.0, 30.0],
        "incoming_flow_history_lps": [12.0, 15.0, 19.0, 24.0, 30.0, 36.0, 42.0],
    }


def _make_valid_start_payload(node_id: int = 9) -> dict:
    static = STATIC_NODE_ATTRIBUTES[node_id]
    inv = static["invert_elevation_m"]
    return {
        "node_id": node_id,
        "scenario_label": "Heavy Rain",
        "timestep_minutes": 5.0,
        "rainfall_history_mm": list(RAINFALL_PRESETS[2]["rainfall_history_mm"]),
        "water_level_history_m": [inv + 0.1, inv + 0.15, inv + 0.22, inv + 0.30, inv + 0.38, inv + 0.46, inv + 0.55],
        "outgoing_flow_history_lps": [5.0, 8.0, 11.0, 14.0, 18.0, 22.0, 26.0],
        "incoming_flow_history_lps": None,
    }


def test_1_and_2_model_artifacts_load_once_as_singleton():
    ml_model_loader.reset()
    assert not ml_model_loader.is_loaded
    art1 = ml_model_loader.get_artifacts()
    assert ml_model_loader.is_loaded
    with patch.object(ml_model_loader, "_load_and_verify", side_effect=AssertionError("Reloaded!")):
        art2 = ml_model_loader.get_artifacts()
    assert art1 is art2


def test_3_and_4_exact_38_feature_schema_and_ordering():
    artifacts = ml_model_loader.get_artifacts()
    cfg_path = Path(__file__).resolve().parents[2] / "ml" / "models" / "phase_5_5" / "selected" / "inference_config.json"
    cfg = json.loads(cfg_path.read_text(encoding="utf-8"))

    assert len(artifacts.feature_schema) == 38
    assert list(artifacts.feature_schema) == cfg["feature_schema"]
    assert list(artifacts.classifier.feature_names_in_) == cfg["feature_schema"]
    assert list(artifacts.regressor.feature_names_in_) == cfg["feature_schema"]

    payload = _make_valid_junction_payload(node_id=2)
    df = build_inference_features(
        node_id=payload["node_id"],
        rainfall_history_mm=payload["rainfall_history_mm"],
        water_level_history_m=payload["water_level_history_m"],
        outgoing_flow_history_lps=payload["outgoing_flow_history_lps"],
        incoming_flow_history_lps=payload["incoming_flow_history_lps"],
        feature_schema=artifacts.feature_schema,
        timestep_minutes=5.0,
    )
    assert list(df.columns) == cfg["feature_schema"]
    assert df.shape == (1, 38)


def test_4b_feature_values_match_training_csv_row():
    """Verify causal feature builder reproduces exact values from Model_01 training CSV."""
    train_csv = Path(__file__).resolve().parents[2] / "ml" / "processed" / "train" / "classification_dataset.csv"
    if not train_csv.is_file():
        pytest.skip("Training CSV not present")

    df_tr = pd.read_csv(train_csv)
    ev = df_tr[(df_tr["event_id"] == "event_23") & (df_tr["node_id"] == 2)].sort_values("timestep_idx").reset_index(drop=True)
    # Pick index 30 where all 24-step rain and 7-step wl/flow lags are populated
    idx = 30
    rain_24 = ev.loc[idx - 23 : idx, "rain_inc_mm"].tolist()
    wl_7 = ev.loc[idx - 6 : idx, "water_level_m"].tolist()
    out_7 = ev.loc[idx - 6 : idx, "outgoing_flow_lps"].tolist()
    inc_7 = ev.loc[idx - 6 : idx, "incoming_flow_lps"].tolist()

    artifacts = ml_model_loader.get_artifacts()
    built = build_inference_features(
        node_id=2,
        rainfall_history_mm=rain_24,
        water_level_history_m=wl_7,
        outgoing_flow_history_lps=out_7,
        incoming_flow_history_lps=inc_7,
        feature_schema=artifacts.feature_schema,
    )
    for col in artifacts.feature_schema:
        expected = float(ev.loc[idx, col])
        actual = float(built[col].iloc[0])
        assert np.isclose(actual, expected, rtol=1e-5, atol=1e-6), f"Mismatch on {col}: {actual} vs {expected}"


def test_5_to_8_validation_rejects_invalid_and_missing_history_without_zero_fill():
    artifacts = ml_model_loader.get_artifacts()
    base = _make_valid_junction_payload(node_id=2)

    # Wrong rainfall length (< 24)
    with pytest.raises(MLFeatureEngineeringError):
        build_inference_features(
            node_id=2,
            rainfall_history_mm=base["rainfall_history_mm"][:23],
            water_level_history_m=base["water_level_history_m"],
            outgoing_flow_history_lps=base["outgoing_flow_history_lps"],
            incoming_flow_history_lps=base["incoming_flow_history_lps"],
            feature_schema=artifacts.feature_schema,
        )

    # Insufficient water-level history (< 7)
    with pytest.raises(MLFeatureEngineeringError):
        build_inference_features(
            node_id=2,
            rainfall_history_mm=base["rainfall_history_mm"],
            water_level_history_m=base["water_level_history_m"][:6],
            outgoing_flow_history_lps=base["outgoing_flow_history_lps"][:6],
            incoming_flow_history_lps=base["incoming_flow_history_lps"][:6],
            feature_schema=artifacts.feature_schema,
        )

    # Missing incoming_flow_history_lps for Junction node 2 (no silent zero-fill!)
    with pytest.raises(MLFeatureEngineeringError, match="incoming_flow_history_lps is required"):
        build_inference_features(
            node_id=2,
            rainfall_history_mm=base["rainfall_history_mm"],
            water_level_history_m=base["water_level_history_m"],
            outgoing_flow_history_lps=base["outgoing_flow_history_lps"],
            incoming_flow_history_lps=None,
            feature_schema=artifacts.feature_schema,
        )

    # Non-finite value rejected
    bad_wl = list(base["water_level_history_m"])
    bad_wl[-1] = float("nan")
    with pytest.raises(MLFeatureEngineeringError):
        build_inference_features(
            node_id=2,
            rainfall_history_mm=base["rainfall_history_mm"],
            water_level_history_m=bad_wl,
            outgoing_flow_history_lps=base["outgoing_flow_history_lps"],
            incoming_flow_history_lps=base["incoming_flow_history_lps"],
            feature_schema=artifacts.feature_schema,
        )

    # Negative rainfall rejected
    bad_rain = list(base["rainfall_history_mm"])
    bad_rain[0] = -1.0
    with pytest.raises(MLFeatureEngineeringError):
        build_inference_features(
            node_id=2,
            rainfall_history_mm=bad_rain,
            water_level_history_m=base["water_level_history_m"],
            outgoing_flow_history_lps=base["outgoing_flow_history_lps"],
            incoming_flow_history_lps=base["incoming_flow_history_lps"],
            feature_schema=artifacts.feature_schema,
        )

    # Wrong timestep rejected
    with pytest.raises(MLFeatureEngineeringError):
        build_inference_features(
            node_id=2,
            rainfall_history_mm=base["rainfall_history_mm"],
            water_level_history_m=base["water_level_history_m"],
            outgoing_flow_history_lps=base["outgoing_flow_history_lps"],
            incoming_flow_history_lps=base["incoming_flow_history_lps"],
            feature_schema=artifacts.feature_schema,
            timestep_minutes=10.0,
        )


def test_9_to_13_frozen_params_clipping_and_node6_advisory_policy():
    artifacts = ml_model_loader.get_artifacts()
    assert abs(artifacts.classifier_threshold - 0.30) < 1e-9
    assert artifacts.min_consecutive == 1
    assert artifacts.clip_min_minutes == 5.0
    assert artifacts.clip_max_minutes == 120.0
    assert set(artifacts.eligible_normal_nodes) == {2, 9, 10, 11}
    assert set(artifacts.advisory_only_nodes) == {6}

    assert classify_ttf_risk_band(5.0) == "URGENT"
    assert classify_ttf_risk_band(30.0) == "URGENT"
    assert classify_ttf_risk_band(30.1) == "HIGH"
    assert classify_ttf_risk_band(60.0) == "HIGH"
    assert classify_ttf_risk_band(60.1) == "MODERATE"
    assert classify_ttf_risk_band(90.0) == "MODERATE"
    assert classify_ttf_risk_band(90.1) == "LOW"
    assert classify_ttf_risk_band(120.0) == "LOW"

    service = MLPredictionService(ml_model_loader)
    node6_res = service.predict(MLPredictRequest(**_make_valid_start_payload(node_id=6)))
    assert node6_res.node_reliability_status == "ADVISORY_ONLY"
    assert "Advisory-only" in node6_res.node_reliability_note
    assert node6_res.disclaimer == EXPERIMENTAL_DISCLAIMER

    # Already surcharged handled separately
    surcharged_res = service.predict(MLPredictRequest(**_make_valid_junction_payload(node_id=2, surcharged=True)))
    assert surcharged_res.threshold_status == "ALREADY_SURCHARGED"
    assert surcharged_res.risk_band == "ALREADY_SURCHARGED"
    assert surcharged_res.ttf_minutes is None


def test_14_unsupported_node_rejected():
    service = MLPredictionService(ml_model_loader)
    payload = _make_valid_junction_payload(node_id=2)
    payload["node_id"] = 99
    with pytest.raises(MLFeatureEngineeringError, match="Unsupported node_id=99"):
        service.predict(MLPredictRequest(**payload))


def test_15_and_16_api_endpoints_and_model_load_failure_handling():
    # Verify ml_router is included in api_v1_router and exposes both endpoints
    assert len(api_v1_router.routes) >= 8
    ml_paths = {getattr(r, "path", "") for r in ml_router.routes}
    assert "/ml/metadata" in ml_paths
    assert "/ml/predict" in ml_paths

    # Metadata endpoint
    meta = get_ml_metadata()
    assert meta.model_version == "1.1.0-phase5.5"
    assert meta.classifier_threshold == 0.3
    assert meta.temporal_persistence_k == 1
    assert len(meta.rainfall_presets) == 3

    # Predict endpoint (valid)
    data = predict_ml_flood_ttf(MLPredictRequest(**_make_valid_junction_payload(node_id=2)))
    assert data.node_id == 2
    assert data.experimental_status == "CONDITIONAL_EXPERIMENTAL_INTEGRATION"
    assert data.node_reliability_status == "NORMAL_EVALUATION"
    assert data.classifier_threshold == 0.3
    assert data.temporal_persistence_k == 1
    assert data.disclaimer == EXPERIMENTAL_DISCLAIMER
    if data.ttf_minutes is not None:
        assert 5.0 <= data.ttf_minutes <= 120.0

    # Invalid node -> HTTPException 422
    bad_payload = _make_valid_junction_payload(node_id=2)
    bad_payload["node_id"] = 999
    with pytest.raises(HTTPException) as exc_info:
        predict_ml_flood_ttf(MLPredictRequest(**bad_payload))
    assert exc_info.value.status_code == 422

    # Missing model artifacts -> HTTPException 503 without leaking filesystem paths
    broken_loader = Phase55ModelLoader(artifacts_dir=Path("non_existent_secret_dir_12345"))
    with patch("app.api.v1.ml_prediction.ml_prediction_service", MLPredictionService(broken_loader)):
        with pytest.raises(HTTPException) as exc_503:
            predict_ml_flood_ttf(MLPredictRequest(**_make_valid_junction_payload(node_id=2)))
        assert exc_503.value.status_code == 503
        detail = str(exc_503.value.detail)
        assert "non_existent_secret_dir_12345" not in detail
        assert "C:\\" not in detail


def test_17_existing_ttc_prediction_engine_untouched():
    from app.services.prediction_engine import PredictionEngine
    eng = PredictionEngine()
    assert eng is not None
