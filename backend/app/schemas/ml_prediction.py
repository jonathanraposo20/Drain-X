"""Pydantic v2 request and response schemas for the isolated Phase 7 ML Predictor."""

from __future__ import annotations

from datetime import datetime
from typing import Dict, List, Literal, Optional
from pydantic import BaseModel, Field

RiskBand = Literal[
    "URGENT",
    "HIGH",
    "MODERATE",
    "LOW",
    "NO_VALID_WARNING",
    "ALREADY_SURCHARGED",
]

ThresholdStatus = Literal[
    "WARNING_ACTIVE",
    "BELOW_THRESHOLD",
    "ALREADY_SURCHARGED",
]

NodeReliabilityStatus = Literal["NORMAL_EVALUATION", "ADVISORY_ONLY"]


class MLPredictRequest(BaseModel):
    """Raw SI scenario history required to compute all 38 causal Phase 5.5 features."""

    node_id: int = Field(..., description="Supported Model_01 1D manhole node ID (2, 6, 9, 10, or 11).")
    scenario_label: str = Field(default="Manual Input", max_length=80)
    reference_timestamp_utc: Optional[datetime] = Field(
        default=None,
        description="Optional ISO 8601 UTC timestamp of the latest observation t.",
    )
    timestep_minutes: float = Field(default=5.0, description="Fixed 5.0-minute sampling interval.")
    rainfall_history_mm: List[float] = Field(
        ...,
        min_length=24,
        max_length=24,
        description="24 consecutive 5-min rainfall depth increments in mm (120 min, oldest to newest).",
    )
    water_level_history_m: List[float] = Field(
        ...,
        min_length=7,
        max_length=24,
        description="7 to 24 consecutive 5-min water-level elevations in meters (oldest to newest).",
    )
    outgoing_flow_history_lps: List[float] = Field(
        ...,
        min_length=7,
        max_length=24,
        description="7 to 24 consecutive 5-min outgoing pipe flow rates in L/s (aligned with water_level_history_m).",
    )
    incoming_flow_history_lps: Optional[List[float]] = Field(
        default=None,
        description="Required for Junction nodes (2, 11); optional/0.0 for Start nodes (6, 9, 10).",
    )


class MLPredictResponse(BaseModel):
    """Advisory response from the isolated Phase 5.5 ML Flood Predictor."""

    prediction_id: str
    node_id: int
    scenario_label: str
    generated_at_utc: str
    experimental_status: Literal["CONDITIONAL_EXPERIMENTAL_INTEGRATION"]
    threshold_status: ThresholdStatus
    warning_triggered: bool
    ttf_minutes: Optional[float] = None
    risk_band: RiskBand
    advisory_classifier_score: float = Field(
        ...,
        description="Uncalibrated Random Forest score (not a calibrated real-world probability).",
    )
    classifier_threshold: float
    prediction_horizon_minutes: float
    model_version: str
    classifier_config: str
    regressor_config: str
    temporal_persistence_k: int
    node_reliability_status: NodeReliabilityStatus
    node_reliability_note: str
    disclaimer: str
    limitations: List[str]


class MLNodeMetadata(BaseModel):
    node_id: int
    node_role: Literal["JUNCTION", "START_NODE"]
    is_start_node: bool
    invert_elevation_m: float
    surface_elevation_m: float
    node_depth_m: float
    reliability_status: NodeReliabilityStatus
    reliability_note: str


class MLNodeHydraulicProfile(BaseModel):
    water_level_history_m: List[float]
    outgoing_flow_history_lps: List[float]
    incoming_flow_history_lps: Optional[List[float]] = None


class MLRainfallPreset(BaseModel):
    id: Literal["LIGHT_RAIN", "MODERATE_RAIN", "HEAVY_RAIN"]
    label: str
    source_event_id: str
    source_partition: str
    rationale: str
    duration_minutes: int
    timestep_minutes: float
    unit: str
    total_120m_mm: float
    peak_intensity_mm_hr: float
    rainfall_history_mm: List[float]
    node_hydraulics: Dict[int, MLNodeHydraulicProfile]


class MLMetadataResponse(BaseModel):
    model_name: str
    model_version: str
    experimental_status: Literal["CONDITIONAL_EXPERIMENTAL_INTEGRATION"]
    dataset: str
    prediction_horizon_minutes: float
    timestep_minutes: float
    classifier_config: str
    regressor_config: str
    classifier_threshold: float
    temporal_persistence_k: int
    regression_clip_bounds_minutes: List[float]
    supported_nodes: List[MLNodeMetadata]
    rainfall_presets: List[MLRainfallPreset]
    disclaimer: str
    limitations: List[str]
