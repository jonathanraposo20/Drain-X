"""Isolated inference service for the Phase 5.5 ML Flood Time-to-Threshold Predictor."""

from __future__ import annotations

import uuid
from datetime import datetime, timezone
from typing import List

import numpy as np

from app.schemas.ml_prediction import (
    MLMetadataResponse,
    MLNodeMetadata,
    MLPredictRequest,
    MLPredictResponse,
    MLRainfallPreset,
    RiskBand,
)
from app.services.ml_feature_builder import build_inference_features
from app.services.ml_model_loader import LoadedMLArtifacts, Phase55ModelLoader, ml_model_loader
from app.services.ml_static_nodes import (
    RAINFALL_PRESETS,
    STATIC_NODE_ATTRIBUTES,
    SUPPORTED_NODE_IDS,
)

EXPERIMENTAL_DISCLAIMER = (
    "Experimental ML prediction based on synthetic drainage simulation data. "
    "This result is advisory only and is not a real-world flood warning."
)

MODEL_LIMITATIONS: List[str] = [
    "Trained on one synthetic drainage network (UrbanFloodBench Model_01).",
    "Not validated on real-world drainage networks.",
    "Not validated on physical DRAIN-X hardware.",
    "Not approved for safety-critical decisions.",
    "Not connected to automatic pump or actuator control.",
]


def classify_ttf_risk_band(ttf_minutes: float) -> RiskBand:
    """Map clipped [5, 120] min TTF prediction to coarse advisory risk bands."""
    if ttf_minutes <= 30.0:
        return "URGENT"
    if ttf_minutes <= 60.0:
        return "HIGH"
    if ttf_minutes <= 90.0:
        return "MODERATE"
    return "LOW"


class MLPredictionService:
    """Stateless inference orchestrator strictly isolated from DRAIN-X TTC and actuators."""

    def __init__(self, loader: Phase55ModelLoader = ml_model_loader) -> None:
        self._loader = loader

    def get_metadata(self) -> MLMetadataResponse:
        artifacts = self._loader.get_artifacts()
        nodes: List[MLNodeMetadata] = []
        for nid in SUPPORTED_NODE_IDS:
            static = STATIC_NODE_ATTRIBUTES[nid]
            is_advisory = nid in artifacts.advisory_only_nodes
            nodes.append(
                MLNodeMetadata(
                    node_id=nid,
                    node_role="START_NODE" if static["is_start_node"] == 1.0 else "JUNCTION",
                    is_start_node=static["is_start_node"] == 1.0,
                    invert_elevation_m=round(static["invert_elevation_m"], 4),
                    surface_elevation_m=round(static["surface_elevation_m"], 4),
                    node_depth_m=round(static["node_depth_m"], 4),
                    reliability_status="ADVISORY_ONLY" if is_advisory else "NORMAL_EVALUATION",
                    reliability_note=(
                        "Advisory-only node: missed the single Phase 6 locked test crossing event at thr=0.30."
                        if is_advisory
                        else "Normal evaluation node in Phase 6 locked test."
                    ),
                )
            )

        presets = [MLRainfallPreset(**preset) for preset in RAINFALL_PRESETS]
        return MLMetadataResponse(
            model_name="DRAIN-X ML Flood Predictor",
            model_version=artifacts.model_version,
            experimental_status="CONDITIONAL_EXPERIMENTAL_INTEGRATION",
            dataset="UrbanFloodBench Model_01",
            prediction_horizon_minutes=120.0,
            timestep_minutes=artifacts.timestep_minutes,
            classifier_config=artifacts.selected_classifier,
            regressor_config=artifacts.selected_regressor,
            classifier_threshold=artifacts.classifier_threshold,
            temporal_persistence_k=artifacts.min_consecutive,
            regression_clip_bounds_minutes=[artifacts.clip_min_minutes, artifacts.clip_max_minutes],
            supported_nodes=nodes,
            rainfall_presets=presets,
            disclaimer=EXPERIMENTAL_DISCLAIMER,
            limitations=MODEL_LIMITATIONS,
        )

    def predict(self, request: MLPredictRequest) -> MLPredictResponse:
        artifacts: LoadedMLArtifacts = self._loader.get_artifacts()

        features_df = build_inference_features(
            node_id=request.node_id,
            rainfall_history_mm=request.rainfall_history_mm,
            water_level_history_m=request.water_level_history_m,
            outgoing_flow_history_lps=request.outgoing_flow_history_lps,
            incoming_flow_history_lps=request.incoming_flow_history_lps,
            feature_schema=artifacts.feature_schema,
            timestep_minutes=request.timestep_minutes,
        )

        # Uncalibrated classifier score (calibrator.joblib is intentionally not used)
        advisory_score = float(artifacts.classifier.predict_proba(features_df)[:, 1][0])
        freeboard_m = float(features_df["freeboard_m"].iloc[0])

        is_advisory_node = request.node_id in artifacts.advisory_only_nodes
        reliability_status = "ADVISORY_ONLY" if is_advisory_node else "NORMAL_EVALUATION"
        reliability_note = (
            "Advisory-only node: Node 6 missed the single Phase 6 locked test crossing event at thr=0.30; treat with extra caution."
            if is_advisory_node
            else "Normal evaluation node in Phase 6 locked test."
        )

        if freeboard_m <= 0.0:
            threshold_status = "ALREADY_SURCHARGED"
            warning_triggered = True
            ttf_minutes = None
            risk_band: RiskBand = "ALREADY_SURCHARGED"
        else:
            warning_triggered = advisory_score >= artifacts.classifier_threshold
            if not warning_triggered:
                threshold_status = "BELOW_THRESHOLD"
                ttf_minutes = None
                risk_band = "NO_VALID_WARNING"
            else:
                raw_ttf = float(artifacts.regressor.predict(features_df)[0])
                clipped_ttf = float(
                    np.clip(raw_ttf, artifacts.clip_min_minutes, artifacts.clip_max_minutes)
                )
                ttf_minutes = round(clipped_ttf, 2)
                threshold_status = "WARNING_ACTIVE"
                risk_band = classify_ttf_risk_band(ttf_minutes)

        ts = (
            request.reference_timestamp_utc.astimezone(timezone.utc).isoformat()
            if request.reference_timestamp_utc is not None
            else datetime.now(timezone.utc).isoformat()
        )

        return MLPredictResponse(
            prediction_id=f"ml-pred-{uuid.uuid4().hex[:12]}",
            node_id=request.node_id,
            scenario_label=request.scenario_label.strip() or "Manual Input",
            generated_at_utc=ts,
            experimental_status="CONDITIONAL_EXPERIMENTAL_INTEGRATION",
            threshold_status=threshold_status,
            warning_triggered=warning_triggered,
            ttf_minutes=ttf_minutes,
            risk_band=risk_band,
            advisory_classifier_score=round(advisory_score, 4),
            classifier_threshold=artifacts.classifier_threshold,
            prediction_horizon_minutes=120.0,
            model_version=artifacts.model_version,
            classifier_config=artifacts.selected_classifier,
            regressor_config=artifacts.selected_regressor,
            temporal_persistence_k=artifacts.min_consecutive,
            node_reliability_status=reliability_status,
            node_reliability_note=reliability_note,
            disclaimer=EXPERIMENTAL_DISCLAIMER,
            limitations=MODEL_LIMITATIONS,
        )


ml_prediction_service = MLPredictionService()
