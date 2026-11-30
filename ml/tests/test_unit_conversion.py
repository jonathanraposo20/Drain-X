"""Unit tests for ml/src/unit_conversion.py."""

import numpy as np
import pandas as pd
import pytest

from ml.src.unit_conversion import (
    CFS_TO_LPS,
    FT2_TO_M2,
    FT_TO_M,
    IN_TO_MM,
    cfs_to_lps,
    convert_1d_edges_dynamic_to_si,
    convert_1d_edges_static_to_si,
    convert_1d_nodes_dynamic_to_si,
    convert_1d_nodes_static_to_si,
    convert_rainfall_to_si,
    feet_to_meters,
    inches_to_mm,
    rainfall_increment_to_intensity_mm_hr,
    sqft_to_sqm,
)


def test_exact_scalar_conversions() -> None:
    assert feet_to_meters(1.0) == pytest.approx(0.3048, rel=1e-12)
    assert feet_to_meters(10.0) == pytest.approx(3.048, rel=1e-12)
    assert sqft_to_sqm(1.0) == pytest.approx(0.09290304, rel=1e-12)
    assert cfs_to_lps(1.0) == pytest.approx(28.316846592, rel=1e-12)
    assert inches_to_mm(1.0) == pytest.approx(25.4, rel=1e-12)


def test_rainfall_5min_increment_not_treated_as_in_per_hr() -> None:
    # 0.1 in in 5 minutes = 2.54 mm in 5 minutes = 30.48 mm/hr
    intensity = rainfall_increment_to_intensity_mm_hr(0.1, step_minutes=5.0)
    assert intensity == pytest.approx(30.48, rel=1e-12)

    with pytest.raises(ValueError):
        rainfall_increment_to_intensity_mm_hr(0.1, step_minutes=0.0)


def test_array_and_series_conversions() -> None:
    arr = np.array([0.0, 1.0, 2.5])
    np.testing.assert_allclose(feet_to_meters(arr), arr * FT_TO_M)
    np.testing.assert_allclose(sqft_to_sqm(arr), arr * FT2_TO_M2)
    np.testing.assert_allclose(cfs_to_lps(arr), arr * CFS_TO_LPS)
    np.testing.assert_allclose(inches_to_mm(arr), arr * IN_TO_MM)


def test_dataframe_conversions_and_double_conversion_guard() -> None:
    nodes_df = pd.DataFrame(
        {
            "node_idx": [2],
            "position_x": [100.0],
            "position_y": [200.0],
            "depth": [5.0],
            "invert_elevation": [290.0],
            "surface_elevation": [295.0],
            "base_area": [12.56],
        }
    )
    si_nodes = convert_1d_nodes_static_to_si(nodes_df)
    assert si_nodes["depth_m"].iloc[0] == pytest.approx(5.0 * 0.3048)
    assert si_nodes["base_area_m2"].iloc[0] == pytest.approx(12.56 * 0.09290304)
    # Original column preserved
    assert si_nodes["depth"].iloc[0] == 5.0

    # Double conversion must raise
    with pytest.raises(ValueError, match="already marked unit_system='SI'"):
        convert_1d_nodes_static_to_si(si_nodes)

    edges_df = pd.DataFrame({"edge_idx": [0], "length": [100.0], "diameter": [2.0], "slope": [0.02]})
    si_edges = convert_1d_edges_static_to_si(edges_df)
    assert si_edges["length_m"].iloc[0] == pytest.approx(30.48)
    assert si_edges["diameter_m"].iloc[0] == pytest.approx(0.6096)
    with pytest.raises(ValueError):
        convert_1d_edges_static_to_si(si_edges)

    dyn_nodes = pd.DataFrame({"timestep": [0], "node_idx": [2], "water_level": [291.0]})
    si_dyn_nodes = convert_1d_nodes_dynamic_to_si(dyn_nodes)
    assert si_dyn_nodes["water_level_m"].iloc[0] == pytest.approx(291.0 * 0.3048)
    with pytest.raises(ValueError):
        convert_1d_nodes_dynamic_to_si(si_dyn_nodes)

    dyn_edges = pd.DataFrame({"timestep": [0], "edge_idx": [0], "flow": [10.0]})
    si_dyn_edges = convert_1d_edges_dynamic_to_si(dyn_edges)
    assert si_dyn_edges["flow_lps"].iloc[0] == pytest.approx(283.16846592)
    with pytest.raises(ValueError):
        convert_1d_edges_dynamic_to_si(si_dyn_edges)

    rain_df = pd.DataFrame({"timestep": [0], "rainfall": [0.2]})
    si_rain = convert_rainfall_to_si(rain_df)
    assert si_rain["rain_inc_mm"].iloc[0] == pytest.approx(5.08)
    assert si_rain["rain_intensity_mm_hr"].iloc[0] == pytest.approx(60.96)
    with pytest.raises(ValueError):
        convert_rainfall_to_si(si_rain)
