"""Leakage-free target generation for 1D drainage manhole surcharge TTF."""

from __future__ import annotations

import numpy as np
import pandas as pd

HORIZON_MINUTES_DEFAULT = 120.0


def generate_node_event_targets(
    series_df: pd.DataFrame,
    surface_elevation_m: float,
    horizon_minutes: float = HORIZON_MINUTES_DEFAULT,
) -> pd.DataFrame:
    """Compute classification and TTF regression targets for one (event, node) series.

    Args:
        series_df: DataFrame sorted by timestep_idx with columns
            ['timestep_idx', 'elapsed_minutes', 'water_level_m'].
        surface_elevation_m: Surcharge threshold in meters.
        horizon_minutes: Prediction lookahead horizon in minutes (default 120.0).

    Returns:
        Copy of series_df with columns:
            - first_crossing_time_min (float, NaN if never crosses)
            - will_cross_within_120min (float: 1.0, 0.0, or NaN if excluded/censored)
            - ttf_minutes (float: >0 and <= horizon_minutes for positives, else NaN)
            - censor_status (str)
            - is_usable_pre_surcharge (bool)
    """
    if series_df.empty:
        raise ValueError("series_df cannot be empty")
    if not series_df["timestep_idx"].is_monotonic_increasing:
        raise ValueError("series_df must be sorted in ascending timestep_idx order")

    out = series_df.copy()
    wl = out["water_level_m"].to_numpy(dtype=float)
    elapsed = out["elapsed_minutes"].to_numpy(dtype=float)
    n = len(out)

    surcharged_mask = wl >= surface_elevation_m
    crossing_indices = np.flatnonzero(surcharged_mask)

    will_cross = np.full(n, np.nan, dtype=float)
    ttf = np.full(n, np.nan, dtype=float)
    status = np.empty(n, dtype=object)
    usable = np.zeros(n, dtype=bool)

    if len(crossing_indices) > 0:
        first_cross_idx = int(crossing_indices[0])
        first_cross_time = float(elapsed[first_cross_idx])
        out["first_crossing_time_min"] = first_cross_time

        for i in range(n):
            if surcharged_mask[i]:
                status[i] = "already_surcharged"
            elif i >= first_cross_idx:
                status[i] = "post_first_crossing"
            else:
                delta_t = first_cross_time - float(elapsed[i])
                if delta_t <= horizon_minutes:
                    status[i] = "observed_crossing"
                    will_cross[i] = 1.0
                    ttf[i] = delta_t
                    usable[i] = True
                else:
                    status[i] = "non_crossing_in_horizon"
                    will_cross[i] = 0.0
                    usable[i] = True
    else:
        out["first_crossing_time_min"] = np.nan
        t_end = float(elapsed[-1])
        for i in range(n):
            if float(elapsed[i]) + horizon_minutes <= t_end:
                status[i] = "non_crossing_in_horizon"
                will_cross[i] = 0.0
                usable[i] = True
            else:
                status[i] = "right_censored"

    out["will_cross_within_120min"] = will_cross
    out["ttf_minutes"] = ttf
    out["censor_status"] = status
    out["is_usable_pre_surcharge"] = usable
    return out
