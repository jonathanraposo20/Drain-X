"""Centralized, idempotency-guarded SI unit conversion utilities for Model_01."""

from __future__ import annotations

from typing import Iterable, Union
import numpy as np
import pandas as pd

# Exact conversion constants (US Customary -> SI)
FT_TO_M: float = 0.3048
FT2_TO_M2: float = 0.09290304
CFS_TO_LPS: float = 28.316846592
IN_TO_MM: float = 25.4
TIMESTEP_MINUTES: float = 5.0

NumericLike = Union[float, int, np.ndarray, pd.Series]


def feet_to_meters(value: NumericLike) -> NumericLike:
    """Convert length/elevation from feet (ft) to meters (m)."""
    return value * FT_TO_M


def sqft_to_sqm(value: NumericLike) -> NumericLike:
    """Convert area from square feet (ft^2) to square meters (m^2)."""
    return value * FT2_TO_M2


def cfs_to_lps(value: NumericLike) -> NumericLike:
    """Convert volumetric flow rate from cubic feet per second (ft^3/s) to L/s."""
    return value * CFS_TO_LPS


def inches_to_mm(value: NumericLike) -> NumericLike:
    """Convert rainfall depth from inches (in) to millimeters (mm)."""
    return value * IN_TO_MM


def rainfall_increment_to_intensity_mm_hr(
    rain_inc_in: NumericLike,
    step_minutes: float = TIMESTEP_MINUTES,
) -> NumericLike:
    """Convert rainfall increment (in per step) to intensity (mm/hr).

    Args:
        rain_inc_in: Rainfall depth accumulated during a single timestep (inches).
        step_minutes: Duration of one timestep in minutes (default 5.0).

    Returns:
        Rainfall intensity in mm/hr.
    """
    if step_minutes <= 0:
        raise ValueError(f"step_minutes must be positive, got {step_minutes}")
    rain_mm = inches_to_mm(rain_inc_in)
    return rain_mm * (60.0 / step_minutes)


def _assert_not_already_si(df: pd.DataFrame, context: str) -> None:
    """Prevent accidental double-conversion of an already SI-converted DataFrame."""
    if df.attrs.get("unit_system") == "SI":
        raise ValueError(
            f"{context}: DataFrame is already marked unit_system='SI'. "
            "Refusing to apply unit conversion twice."
        )


def convert_1d_nodes_static_to_si(df: pd.DataFrame) -> pd.DataFrame:
    """Return a copy of 1d_nodes_static with explicit SI columns (*_m, *_m2)."""
    _assert_not_already_si(df, "convert_1d_nodes_static_to_si")
    out = df.copy()
    out["position_x_m"] = feet_to_meters(out["position_x"])
    out["position_y_m"] = feet_to_meters(out["position_y"])
    out["depth_m"] = feet_to_meters(out["depth"])
    out["invert_elevation_m"] = feet_to_meters(out["invert_elevation"])
    out["surface_elevation_m"] = feet_to_meters(out["surface_elevation"])
    out["base_area_m2"] = sqft_to_sqm(out["base_area"])
    out.attrs["unit_system"] = "SI"
    return out


def convert_1d_edges_static_to_si(df: pd.DataFrame) -> pd.DataFrame:
    """Return a copy of 1d_edges_static with explicit SI columns (*_m).

    Note: slope (ft/ft == m/m) and Manning's roughness (dimensionless/empirical)
    are preserved as dimensionless/native model coefficients.
    """
    _assert_not_already_si(df, "convert_1d_edges_static_to_si")
    out = df.copy()
    out["length_m"] = feet_to_meters(out["length"])
    out["diameter_m"] = feet_to_meters(out["diameter"])
    out.attrs["unit_system"] = "SI"
    return out


def convert_1d_nodes_dynamic_to_si(df: pd.DataFrame) -> pd.DataFrame:
    """Return a copy of 1d_nodes_dynamic with water_level_m (m)."""
    _assert_not_already_si(df, "convert_1d_nodes_dynamic_to_si")
    out = df.copy()
    out["water_level_m"] = feet_to_meters(out["water_level"])
    out.attrs["unit_system"] = "SI"
    return out


def convert_1d_edges_dynamic_to_si(df: pd.DataFrame) -> pd.DataFrame:
    """Return a copy of 1d_edges_dynamic with flow_lps (L/s)."""
    _assert_not_already_si(df, "convert_1d_edges_dynamic_to_si")
    out = df.copy()
    out["flow_lps"] = cfs_to_lps(out["flow"])
    out.attrs["unit_system"] = "SI"
    return out


def convert_rainfall_to_si(
    df: pd.DataFrame,
    rain_col: str = "rainfall",
    step_minutes: float = TIMESTEP_MINUTES,
) -> pd.DataFrame:
    """Return a copy of rainfall DataFrame with rain_inc_mm and rain_intensity_mm_hr."""
    _assert_not_already_si(df, "convert_rainfall_to_si")
    out = df.copy()
    out["rain_inc_mm"] = inches_to_mm(out[rain_col])
    out["rain_intensity_mm_hr"] = rainfall_increment_to_intensity_mm_hr(
        out[rain_col], step_minutes=step_minutes
    )
    out.attrs["unit_system"] = "SI"
    return out
