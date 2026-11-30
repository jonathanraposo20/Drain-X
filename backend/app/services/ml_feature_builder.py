"""Causal SI feature engineering for isolated Phase 5.5 ML inference.

Reproduces the exact 38-feature schema and causal lag formulas from
`ml/src/feature_engineering.py` without fabricating or zero-filling missing history.
"""

from __future__ import annotations

import math
from typing import Dict, List, Optional, Sequence

import pandas as pd

from app.services.ml_static_nodes import STATIC_NODE_ATTRIBUTES, SUPPORTED_NODE_IDS

REQUIRED_RAINFALL_STEPS = 24
MIN_WL_FLOW_STEPS = 7
MAX_WL_FLOW_STEPS = 24


class MLFeatureEngineeringError(ValueError):
    """Raised when raw time-series inputs cannot produce valid causal features."""


def _validate_finite_series(name: str, values: Sequence[float]) -> List[float]:
    cleaned: List[float] = []
    for idx, val in enumerate(values):
        fval = float(val)
        if not math.isfinite(fval):
            raise MLFeatureEngineeringError(f"{name}[{idx}] must be a finite number.")
        cleaned.append(fval)
    return cleaned


def build_inference_features(
    *,
    node_id: int,
    rainfall_history_mm: Sequence[float],
    water_level_history_m: Sequence[float],
    outgoing_flow_history_lps: Sequence[float],
    incoming_flow_history_lps: Optional[Sequence[float]],
    feature_schema: Sequence[str],
    timestep_minutes: float = 5.0,
) -> pd.DataFrame:
    """Transform validated raw SI time-series inputs into a 1-row, 38-column DataFrame."""
    if node_id not in SUPPORTED_NODE_IDS:
        raise MLFeatureEngineeringError(
            f"Unsupported node_id={node_id}. Supported nodes: {list(SUPPORTED_NODE_IDS)}."
        )
    if abs(float(timestep_minutes) - 5.0) > 1e-9:
        raise MLFeatureEngineeringError("timestep_minutes must be 5.0 to match the frozen model.")

    rain = _validate_finite_series("rainfall_history_mm", rainfall_history_mm)
    if len(rain) != REQUIRED_RAINFALL_STEPS:
        raise MLFeatureEngineeringError(
            f"rainfall_history_mm must contain exactly {REQUIRED_RAINFALL_STEPS} consecutive 5-min values (120 min)."
        )
    if any(r < 0.0 or r > 500.0 for r in rain):
        raise MLFeatureEngineeringError("rainfall_history_mm values must be between 0.0 and 500.0 mm.")

    wl = _validate_finite_series("water_level_history_m", water_level_history_m)
    out_flow = _validate_finite_series("outgoing_flow_history_lps", outgoing_flow_history_lps)

    if len(wl) < MIN_WL_FLOW_STEPS or len(wl) > MAX_WL_FLOW_STEPS:
        raise MLFeatureEngineeringError(
            f"water_level_history_m must contain between {MIN_WL_FLOW_STEPS} and {MAX_WL_FLOW_STEPS} consecutive 5-min values."
        )
    if len(out_flow) != len(wl):
        raise MLFeatureEngineeringError(
            "outgoing_flow_history_lps must have the same length as water_level_history_m."
        )

    static = STATIC_NODE_ATTRIBUTES[node_id]
    invert_m = static["invert_elevation_m"]
    surface_m = static["surface_elevation_m"]
    depth_m = static["node_depth_m"]

    if any(w < invert_m - 1.0 or w > surface_m + 10.0 for w in wl):
        raise MLFeatureEngineeringError(
            f"water_level_history_m contains physically implausible values for node {node_id} "
            f"(invert={invert_m:.2f} m, surface={surface_m:.2f} m)."
        )

    is_start = static["is_start_node"] == 1.0
    if is_start:
        if incoming_flow_history_lps is None:
            inc_flow = [0.0] * len(wl)
        else:
            inc_flow = _validate_finite_series("incoming_flow_history_lps", incoming_flow_history_lps)
            if len(inc_flow) != len(wl):
                raise MLFeatureEngineeringError(
                    "incoming_flow_history_lps must have the same length as water_level_history_m."
                )
            if any(abs(v) > 1e-9 for v in inc_flow):
                raise MLFeatureEngineeringError(
                    f"Node {node_id} is a Start node with 0 incoming 1D pipes; incoming_flow_history_lps must be 0.0 or omitted."
                )
    else:
        if incoming_flow_history_lps is None:
            raise MLFeatureEngineeringError(
                f"Node {node_id} is a Junction node with incoming 1D pipe(s); incoming_flow_history_lps is required."
            )
        inc_flow = _validate_finite_series("incoming_flow_history_lps", incoming_flow_history_lps)
        if len(inc_flow) != len(wl):
            raise MLFeatureEngineeringError(
                "incoming_flow_history_lps must have the same length as water_level_history_m."
            )

    # Causal water-level features at final index t = -1
    wl_t = wl[-1]
    wl_change_5m = wl[-1] - wl[-2]
    wl_change_15m = wl[-1] - wl[-4]
    wl_change_30m = wl[-1] - wl[-7]
    wl_rate_15m_t = wl_change_15m / 15.0
    wl_rate_15m_t_minus_15m = (wl[-4] - wl[-7]) / 15.0
    wl_accel_15m = (wl_rate_15m_t - wl_rate_15m_t_minus_15m) / 15.0

    # Causal rainfall features at final index t = -1
    rain_inc = rain[-1]
    rain_intensity = rain_inc * (60.0 / 5.0)
    rain_cum_15m = sum(rain[-3:])
    rain_cum_30m = sum(rain[-6:])
    rain_cum_60m = sum(rain[-12:])
    rain_cum_120m = sum(rain[-24:])

    # Causal flow features at final index t = -1
    out_t = out_flow[-1]
    inc_t = inc_flow[-1]
    out_chg_15m = out_flow[-1] - out_flow[-4]
    out_chg_30m = out_flow[-1] - out_flow[-7]
    inc_chg_15m = inc_flow[-1] - inc_flow[-4]
    inc_chg_30m = inc_flow[-1] - inc_flow[-7]

    row: Dict[str, float] = {
        "water_level_m": wl_t,
        "invert_elevation_m": invert_m,
        "surface_elevation_m": surface_m,
        "node_depth_m": depth_m,
        "freeboard_m": surface_m - wl_t,
        "fill_ratio": (wl_t - invert_m) / depth_m,
        "wl_change_5m_m": wl_change_5m,
        "wl_change_15m_m": wl_change_15m,
        "wl_change_30m_m": wl_change_30m,
        "wl_rate_15m_m_per_min": wl_rate_15m_t,
        "wl_accel_15m_m_per_min2": wl_accel_15m,
        "rain_inc_mm": rain_inc,
        "rain_intensity_mm_hr": rain_intensity,
        "rain_cum_15m_mm": rain_cum_15m,
        "rain_cum_30m_mm": rain_cum_30m,
        "rain_cum_60m_mm": rain_cum_60m,
        "rain_cum_120m_mm": rain_cum_120m,
        "outgoing_flow_lps": out_t,
        "incoming_flow_lps": inc_t,
        "net_inflow_lps": inc_t - out_t,
        "outgoing_flow_change_15m_lps": out_chg_15m,
        "outgoing_flow_change_30m_lps": out_chg_30m,
        "outgoing_flow_trend_15m_lps_per_min": out_chg_15m / 15.0,
        "outgoing_flow_trend_30m_lps_per_min": out_chg_30m / 30.0,
        "incoming_flow_change_15m_lps": inc_chg_15m,
        "incoming_flow_change_30m_lps": inc_chg_30m,
        "base_area_m2": static["base_area_m2"],
        "node_has_drop_inlet": static["node_has_drop_inlet"],
        "is_start_node": static["is_start_node"],
        "in_pipe_count": static["in_pipe_count"],
        "out_pipe_length_m": static["out_pipe_length_m"],
        "out_pipe_diameter_m": static["out_pipe_diameter_m"],
        "out_pipe_slope": static["out_pipe_slope"],
        "out_pipe_roughness": static["out_pipe_roughness"],
        "in_pipe_diameter_m": static["in_pipe_diameter_m"],
        "in_pipe_slope": static["in_pipe_slope"],
        "coupled_2d_area_m2": static["coupled_2d_area_m2"],
        "coupled_2d_flow_accum": static["coupled_2d_flow_accum"],
    }

    ordered_cols = list(feature_schema)
    missing = [col for col in ordered_cols if col not in row]
    if missing:
        raise MLFeatureEngineeringError(f"Missing engineered features: {missing}")

    df = pd.DataFrame([[row[col] for col in ordered_cols]], columns=ordered_cols)
    if df.isna().any().any():
        raise MLFeatureEngineeringError("Engineered feature vector contains NaN values.")
    return df
