"""Unit tests for ml/src/feature_engineering.py including future-leakage verification."""

import numpy as np
import pandas as pd
import pytest

from ml.src.data_loader import EventDynamicData, StaticNetwork
from ml.src.feature_engineering import FEATURE_COLUMNS, build_node_event_features


def _make_synthetic_network() -> StaticNetwork:
    nodes_1d_si = pd.DataFrame(
        {
            "node_idx": [2, 11],
            "node_name": ["DMH-3", "INLET-5"],
            "node_type": ["Junction", "Junction"],
            "node_status": ["Junction w/o drop inlet", "Junction with drop inlet"],
            "invert_elevation_m": [90.0, 92.0],
            "surface_elevation_m": [92.0, 94.0],
            "depth_m": [2.0, 2.0],
            "base_area_m2": [1.167, 1.167],
        }
    )
    edges_1d_si = pd.DataFrame(
        {
            "edge_idx": [13, 14],
            "length_m": [40.0, 35.0],
            "diameter_m": [0.6, 0.5],
            "slope": [0.02, 0.03],
            "roughness": [0.02, 0.02],
        }
    )
    edge_index_1d = pd.DataFrame({"edge_idx": [13, 14], "from_node": [2, 11], "to_node": [1, 2]})
    connections_1d2d = pd.DataFrame({"connection_idx": [0, 1], "node_1d": [2, 11], "node_2d": [2952, 1503]})
    nodes_2d_static = pd.DataFrame(
        {"node_idx": [2952, 1503], "area_m2": [50.0, 40.0], "flow_accumulation": [5, 3]}
    )
    node_edge_map = {
        2: {"incoming_edges": [14], "outgoing_edges": [13], "node_2d": 2952},
        11: {"incoming_edges": [], "outgoing_edges": [14], "node_2d": 1503},
    }
    return StaticNetwork(
        nodes_1d_si=nodes_1d_si,
        edges_1d_si=edges_1d_si,
        edge_index_1d=edge_index_1d,
        connections_1d2d=connections_1d2d,
        nodes_2d_static=nodes_2d_static,
        node_edge_map=node_edge_map,
    )


def _make_event_data(n_steps: int = 30, wl_override_at_20: float | None = None) -> EventDynamicData:
    steps = np.arange(n_steps, dtype=int)
    timesteps = pd.DataFrame({"timestep_idx": steps, "timestamp": [f"2025-10-02 00:{i:02d}:00" for i in steps]})
    wls = np.linspace(90.0, 91.5, n_steps)
    if wl_override_at_20 is not None:
        wls[20] = wl_override_at_20
    nodes_1d_si = pd.DataFrame({"timestep": steps, "node_idx": 2, "water_level_m": wls})

    e13 = pd.DataFrame({"timestep": steps, "edge_idx": 13, "flow_lps": steps.astype(float) * 2.0})
    e14 = pd.DataFrame({"timestep": steps, "edge_idx": 14, "flow_lps": steps.astype(float) * 1.5})
    edges_1d_si = pd.concat([e13, e14], ignore_index=True)

    rain_si = pd.DataFrame(
        {
            "timestep": steps,
            "rain_inc_mm": np.full(n_steps, 1.0),
            "rain_intensity_mm_hr": np.full(n_steps, 12.0),
        }
    )
    return EventDynamicData("event_test", timesteps, nodes_1d_si, edges_1d_si, rain_si)


def test_historical_rolling_and_missing_history_nan() -> None:
    net = _make_synthetic_network()
    ev = _make_event_data(n_steps=30)
    feats = build_node_event_features(ev, node_id=2, static_net=net)

    # All expected feature columns exist
    for col in FEATURE_COLUMNS:
        assert col in feats.columns

    # Missing history at t=0
    assert np.isnan(feats.loc[0, "wl_change_5m_m"])
    assert np.isnan(feats.loc[2, "wl_change_15m_m"])
    assert not np.isnan(feats.loc[3, "wl_change_15m_m"])
    assert np.isnan(feats.loc[22, "rain_cum_120m_mm"])
    assert feats.loc[23, "rain_cum_120m_mm"] == pytest.approx(24.0)
    assert feats.loc[2, "rain_cum_15m_mm"] == pytest.approx(3.0)

    # Freeboard & fill ratio
    assert feats.loc[0, "freeboard_m"] == pytest.approx(2.0)
    assert feats.loc[0, "fill_ratio"] == pytest.approx(0.0)


def test_no_future_leakage_perturbation() -> None:
    """Perturbing future t=20 must NOT alter any feature at t <= 19."""
    net = _make_synthetic_network()
    ev_base = _make_event_data(n_steps=30)
    ev_pert = _make_event_data(n_steps=30, wl_override_at_20=99.9)

    f_base = build_node_event_features(ev_base, node_id=2, static_net=net)
    f_pert = build_node_event_features(ev_pert, node_id=2, static_net=net)

    pd.testing.assert_frame_equal(
        f_base.loc[:19, FEATURE_COLUMNS],
        f_pert.loc[:19, FEATURE_COLUMNS],
    )
