"""Unit tests for ml/src/target_generation.py covering all edge cases."""

import numpy as np
import pandas as pd
import pytest

from ml.src.target_generation import generate_node_event_targets


def _make_series(water_levels: list[float]) -> pd.DataFrame:
    steps = np.arange(len(water_levels), dtype=int)
    return pd.DataFrame(
        {
            "timestep_idx": steps,
            "elapsed_minutes": steps.astype(float) * 5.0,
            "water_level_m": np.array(water_levels, dtype=float),
        }
    )


def test_crossing_at_exact_120_and_5_minutes() -> None:
    # Threshold = 10.0 m. Crossing at step 30 (elapsed = 150 min).
    wls = [9.0] * 30 + [10.0, 10.2, 9.8, 9.5]
    df = _make_series(wls)
    res = generate_node_event_targets(df, surface_elevation_m=10.0, horizon_minutes=120.0)

    # Step 5 (25 min): TTF = 150 - 25 = 125 min (> 120) -> label 0
    assert res.loc[5, "will_cross_within_120min"] == 0.0
    assert np.isnan(res.loc[5, "ttf_minutes"])
    assert res.loc[5, "censor_status"] == "non_crossing_in_horizon"
    assert bool(res.loc[5, "is_usable_pre_surcharge"]) is True

    # Step 6 (30 min): TTF = 150 - 30 = 120 min (exactly 120) -> label 1
    assert res.loc[6, "will_cross_within_120min"] == 1.0
    assert res.loc[6, "ttf_minutes"] == pytest.approx(120.0)
    assert res.loc[6, "censor_status"] == "observed_crossing"
    assert bool(res.loc[6, "is_usable_pre_surcharge"]) is True

    # Step 29 (145 min): TTF = 150 - 145 = 5 min -> label 1
    assert res.loc[29, "will_cross_within_120min"] == 1.0
    assert res.loc[29, "ttf_minutes"] == pytest.approx(5.0)
    assert res.loc[29, "censor_status"] == "observed_crossing"
    assert bool(res.loc[29, "is_usable_pre_surcharge"]) is True

    # Step 30 & 31: already surcharged -> excluded
    assert res.loc[30, "censor_status"] == "already_surcharged"
    assert bool(res.loc[30, "is_usable_pre_surcharge"]) is False
    assert np.isnan(res.loc[30, "will_cross_within_120min"])
    assert res.loc[31, "censor_status"] == "already_surcharged"
    assert bool(res.loc[31, "is_usable_pre_surcharge"]) is False

    # Step 32 (water_level dipped back to 9.8 after first crossing): post_first_crossing -> excluded
    assert res.loc[32, "censor_status"] == "post_first_crossing"
    assert bool(res.loc[32, "is_usable_pre_surcharge"]) is False


def test_no_crossing_and_right_censoring_near_end() -> None:
    # 30 steps: elapsed 0..145 min, never crosses 10.0
    df = _make_series([9.0] * 30)
    res = generate_node_event_targets(df, surface_elevation_m=10.0, horizon_minutes=120.0)

    # t=25 (step 5): 25 + 120 = 145 <= 145 -> observable full 120m window -> label 0
    assert res.loc[5, "will_cross_within_120min"] == 0.0
    assert res.loc[5, "censor_status"] == "non_crossing_in_horizon"
    assert bool(res.loc[5, "is_usable_pre_surcharge"]) is True

    # t=30 (step 6): 30 + 120 = 150 > 145 -> right-censored!
    assert np.isnan(res.loc[6, "will_cross_within_120min"])
    assert np.isnan(res.loc[6, "ttf_minutes"])
    assert res.loc[6, "censor_status"] == "right_censored"
    assert bool(res.loc[6, "is_usable_pre_surcharge"]) is False


def test_already_surcharged_at_t0() -> None:
    df = _make_series([10.5, 10.6, 10.7])
    res = generate_node_event_targets(df, surface_elevation_m=10.0, horizon_minutes=120.0)
    assert (res["censor_status"] == "already_surcharged").all()
    assert (~res["is_usable_pre_surcharge"]).all()
    assert res["will_cross_within_120min"].isna().all()
