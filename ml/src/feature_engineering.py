"""Causal temporal and static feature engineering in SI units."""

from __future__ import annotations

from typing import Dict, List

import numpy as np
import pandas as pd

from ml.src.data_loader import EventDynamicData, StaticNetwork
from ml.src.unit_conversion import TIMESTEP_MINUTES

FEATURE_COLUMNS: List[str] = [
    # Water-level features (SI)
    "water_level_m",
    "invert_elevation_m",
    "surface_elevation_m",
    "node_depth_m",
    "freeboard_m",
    "fill_ratio",
    "wl_change_5m_m",
    "wl_change_15m_m",
    "wl_change_30m_m",
    "wl_rate_15m_m_per_min",
    "wl_accel_15m_m_per_min2",
    # Rainfall features (SI, event-level uniform)
    "rain_inc_mm",
    "rain_intensity_mm_hr",
    "rain_cum_15m_mm",
    "rain_cum_30m_mm",
    "rain_cum_60m_mm",
    "rain_cum_120m_mm",
    # Connected-edge flow features (SI)
    "outgoing_flow_lps",
    "incoming_flow_lps",
    "net_inflow_lps",
    "outgoing_flow_change_15m_lps",
    "outgoing_flow_change_30m_lps",
    "outgoing_flow_trend_15m_lps_per_min",
    "outgoing_flow_trend_30m_lps_per_min",
    "incoming_flow_change_15m_lps",
    "incoming_flow_change_30m_lps",
    # Static infrastructure features (SI / verified attributes)
    "base_area_m2",
    "node_has_drop_inlet",
    "is_start_node",
    "in_pipe_count",
    "out_pipe_length_m",
    "out_pipe_diameter_m",
    "out_pipe_slope",
    "out_pipe_roughness",
    "in_pipe_diameter_m",
    "in_pipe_slope",
    "coupled_2d_area_m2",
    "coupled_2d_flow_accum",
]


def _extract_static_node_features(node_id: int, static_net: StaticNetwork) -> Dict[str, float]:
    """Extract verified static infrastructure attributes for a single 1D node."""
    node_row = static_net.nodes_1d_si.loc[static_net.nodes_1d_si["node_idx"] == node_id].iloc[0]
    edge_info = static_net.node_edge_map[node_id]
    inc_edges: List[int] = list(edge_info["incoming_edges"])  # type: ignore[arg-type]
    out_edges: List[int] = list(edge_info["outgoing_edges"])  # type: ignore[arg-type]
    node_2d = edge_info["node_2d"]

    out_e_df = static_net.edges_1d_si[static_net.edges_1d_si["edge_idx"].isin(out_edges)]
    in_e_df = static_net.edges_1d_si[static_net.edges_1d_si["edge_idx"].isin(inc_edges)]

    if node_2d is not None:
        c2d = static_net.nodes_2d_static.loc[static_net.nodes_2d_static["node_idx"] == node_2d].iloc[0]
        coupled_area = float(c2d["area_m2"])
        coupled_accum = float(c2d["flow_accumulation"])
    else:
        coupled_area = 0.0
        coupled_accum = 0.0

    return {
        "invert_elevation_m": float(node_row["invert_elevation_m"]),
        "surface_elevation_m": float(node_row["surface_elevation_m"]),
        "node_depth_m": float(node_row["depth_m"]),
        "base_area_m2": float(node_row["base_area_m2"]),
        "node_has_drop_inlet": 1.0 if "with drop inlet" in str(node_row["node_status"]) else 0.0,
        "is_start_node": 1.0 if str(node_row["node_type"]) == "Start" else 0.0,
        "in_pipe_count": float(len(inc_edges)),
        "out_pipe_length_m": float(out_e_df["length_m"].mean()) if not out_e_df.empty else 0.0,
        "out_pipe_diameter_m": float(out_e_df["diameter_m"].mean()) if not out_e_df.empty else 0.0,
        "out_pipe_slope": float(out_e_df["slope"].mean()) if not out_e_df.empty else 0.0,
        "out_pipe_roughness": float(out_e_df["roughness"].mean()) if not out_e_df.empty else 0.0,
        "in_pipe_diameter_m": float(in_e_df["diameter_m"].mean()) if not in_e_df.empty else 0.0,
        "in_pipe_slope": float(in_e_df["slope"].mean()) if not in_e_df.empty else 0.0,
        "coupled_2d_area_m2": coupled_area,
        "coupled_2d_flow_accum": coupled_accum,
    }


def build_node_event_features(
    event_data: EventDynamicData,
    node_id: int,
    static_net: StaticNetwork,
    step_minutes: float = TIMESTEP_MINUTES,
) -> pd.DataFrame:
    """Build strictly causal temporal + static features for one (event, node) series."""
    static_feats = _extract_static_node_features(node_id, static_net)
    edge_info = static_net.node_edge_map[node_id]
    inc_edges: List[int] = list(edge_info["incoming_edges"])  # type: ignore[arg-type]
    out_edges: List[int] = list(edge_info["outgoing_edges"])  # type: ignore[arg-type]

    # 1D node water level aligned with timesteps
    node_dyn = (
        event_data.nodes_1d_si[event_data.nodes_1d_si["node_idx"] == node_id][
            ["timestep", "water_level_m"]
        ]
        .sort_values("timestep")
        .reset_index(drop=True)
    )

    df = event_data.timesteps.rename(columns={"timestep_idx": "timestep"}).merge(
        node_dyn, on="timestep", how="inner", validate="one_to_one"
    )
    df = df.merge(
        event_data.rainfall_si[["timestep", "rain_inc_mm", "rain_intensity_mm_hr"]],
        on="timestep",
        how="inner",
        validate="one_to_one",
    )

    # Outgoing & incoming 1D edge flows aggregated per timestep
    if out_edges:
        out_flow = (
            event_data.edges_1d_si[event_data.edges_1d_si["edge_idx"].isin(out_edges)]
            .groupby("timestep", as_index=False)["flow_lps"]
            .sum()
            .rename(columns={"flow_lps": "outgoing_flow_lps"})
        )
        df = df.merge(out_flow, on="timestep", how="left", validate="one_to_one")
    else:
        df["outgoing_flow_lps"] = 0.0

    if inc_edges:
        in_flow = (
            event_data.edges_1d_si[event_data.edges_1d_si["edge_idx"].isin(inc_edges)]
            .groupby("timestep", as_index=False)["flow_lps"]
            .sum()
            .rename(columns={"flow_lps": "incoming_flow_lps"})
        )
        df = df.merge(in_flow, on="timestep", how="left", validate="one_to_one")
    else:
        df["incoming_flow_lps"] = 0.0

    df = df.sort_values("timestep").reset_index(drop=True)
    df["timestep_idx"] = df["timestep"].astype(int)
    df["elapsed_minutes"] = df["timestep_idx"].astype(float) * step_minutes
    df["event_id"] = event_data.event_id
    df["node_id"] = int(node_id)
    df["sample_id"] = df["timestep_idx"].map(lambda t: f"{event_data.event_id}_n{node_id}_t{t}")

    # Assign static attributes
    for col, val in static_feats.items():
        df[col] = val

    # Water-level causal features
    df["freeboard_m"] = df["surface_elevation_m"] - df["water_level_m"]
    df["fill_ratio"] = (df["water_level_m"] - df["invert_elevation_m"]) / df["node_depth_m"]
    df["wl_change_5m_m"] = df["water_level_m"] - df["water_level_m"].shift(1)
    df["wl_change_15m_m"] = df["water_level_m"] - df["water_level_m"].shift(3)
    df["wl_change_30m_m"] = df["water_level_m"] - df["water_level_m"].shift(6)
    df["wl_rate_15m_m_per_min"] = df["wl_change_15m_m"] / 15.0
    df["wl_accel_15m_m_per_min2"] = (
        df["wl_rate_15m_m_per_min"] - df["wl_rate_15m_m_per_min"].shift(3)
    ) / 15.0

    # Rainfall causal rolling accumulations (5-min steps: 3, 6, 12, 24)
    df["rain_cum_15m_mm"] = df["rain_inc_mm"].rolling(window=3, min_periods=3).sum()
    df["rain_cum_30m_mm"] = df["rain_inc_mm"].rolling(window=6, min_periods=6).sum()
    df["rain_cum_60m_mm"] = df["rain_inc_mm"].rolling(window=12, min_periods=12).sum()
    df["rain_cum_120m_mm"] = df["rain_inc_mm"].rolling(window=24, min_periods=24).sum()

    # Flow causal features
    df["net_inflow_lps"] = df["incoming_flow_lps"] - df["outgoing_flow_lps"]
    df["outgoing_flow_change_15m_lps"] = df["outgoing_flow_lps"] - df["outgoing_flow_lps"].shift(3)
    df["outgoing_flow_change_30m_lps"] = df["outgoing_flow_lps"] - df["outgoing_flow_lps"].shift(6)
    df["outgoing_flow_trend_15m_lps_per_min"] = df["outgoing_flow_change_15m_lps"] / 15.0
    df["outgoing_flow_trend_30m_lps_per_min"] = df["outgoing_flow_change_30m_lps"] / 30.0
    df["incoming_flow_change_15m_lps"] = df["incoming_flow_lps"] - df["incoming_flow_lps"].shift(3)
    df["incoming_flow_change_30m_lps"] = df["incoming_flow_lps"] - df["incoming_flow_lps"].shift(6)

    return df
