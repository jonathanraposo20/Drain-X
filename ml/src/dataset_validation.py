"""Automated quality, schema, unit, and leakage checks for Phase 3 datasets."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List, Sequence

import numpy as np
import pandas as pd

from ml.src.feature_engineering import FEATURE_COLUMNS


@dataclass(frozen=True)
class ValidationCheckResult:
    """Result of a single automated dataset validation check."""

    check_name: str
    passed: bool
    details: str


def validate_phase3_datasets(
    partitions: Dict[str, pd.DataFrame],
    valid_node_ids: Sequence[int],
    horizon_minutes: float = 120.0,
) -> List[ValidationCheckResult]:
    """Run all automated target, feature, unit, and leakage checks."""
    results: List[ValidationCheckResult] = []
    valid_nodes_set = set(int(n) for n in valid_node_ids)

    all_dfs = []
    for part_name, df in partitions.items():
        tmp = df.copy()
        tmp["_partition"] = part_name
        all_dfs.append(tmp)
    combined = pd.concat(all_dfs, ignore_index=True)

    # 1. Duplicate sample_id
    dup_count = int(combined["sample_id"].duplicated().sum())
    results.append(
        ValidationCheckResult(
            "no_duplicate_sample_ids",
            dup_count == 0,
            f"Duplicate sample_id count={dup_count}",
        )
    )

    # 2. Missing classification targets
    missing_cls = int(combined["will_cross_within_120min"].isna().sum())
    valid_cls_vals = set(combined["will_cross_within_120min"].dropna().unique().tolist()).issubset({0.0, 1.0})
    results.append(
        ValidationCheckResult(
            "valid_classification_targets",
            missing_cls == 0 and valid_cls_vals,
            f"missing={missing_cls}, values_subset_of_0_1={valid_cls_vals}",
        )
    )

    # 3. TTF bounds for positives & NaN for negatives
    pos = combined[combined["will_cross_within_120min"] == 1.0]
    neg = combined[combined["will_cross_within_120min"] == 0.0]
    pos_missing_ttf = int(pos["ttf_minutes"].isna().sum())
    pos_bad_ttf = int(((pos["ttf_minutes"] <= 0.0) | (pos["ttf_minutes"] > horizon_minutes)).sum())
    neg_nonnull_ttf = int(neg["ttf_minutes"].notna().sum())
    results.append(
        ValidationCheckResult(
            "valid_ttf_regression_targets",
            pos_missing_ttf == 0 and pos_bad_ttf == 0 and neg_nonnull_ttf == 0,
            f"pos_missing={pos_missing_ttf}, pos_out_of_range={pos_bad_ttf}, neg_nonnull={neg_nonnull_ttf}",
        )
    )

    # 4. Freeboard consistency & no already-surcharged rows
    fb_diff = float((combined["freeboard_m"] - (combined["surface_elevation_m"] - combined["water_level_m"])).abs().max())
    surcharged_rows = int((combined["water_level_m"] >= combined["surface_elevation_m"]).sum())
    results.append(
        ValidationCheckResult(
            "freeboard_and_pre_surcharge_only",
            fb_diff < 1e-6 and surcharged_rows == 0,
            f"max_freeboard_diff={fb_diff:.2e}, surcharged_rows={surcharged_rows}",
        )
    )

    # 5. Fill ratio consistency
    expected_fill = (combined["water_level_m"] - combined["invert_elevation_m"]) / combined["node_depth_m"]
    fill_diff = float((combined["fill_ratio"] - expected_fill).abs().max())
    results.append(
        ValidationCheckResult(
            "fill_ratio_consistency",
            fill_diff < 1e-6,
            f"max_fill_ratio_diff={fill_diff:.2e}",
        )
    )

    # 6. Unit conversion consistency (rain intensity == rain_inc * 12)
    rain_diff = float((combined["rain_intensity_mm_hr"] - combined["rain_inc_mm"] * 12.0).abs().max())
    results.append(
        ValidationCheckResult(
            "unit_conversion_rainfall_intensity",
            rain_diff < 1e-6,
            f"max_rain_intensity_diff={rain_diff:.2e}",
        )
    )

    # 7. Timestamp ordering within each (event_id, node_id)
    ordering_ok = True
    bad_groups = 0
    for (_, _), grp in combined.groupby(["event_id", "node_id"], sort=False):
        if not grp["timestep_idx"].is_monotonic_increasing:
            ordering_ok = False
            bad_groups += 1
    results.append(
        ValidationCheckResult(
            "timestamp_monotonic_ordering",
            ordering_ok,
            f"out_of_order_groups={bad_groups}",
        )
    )

    # 8. Valid node mapping
    observed_nodes = set(combined["node_id"].astype(int).unique().tolist())
    nodes_ok = observed_nodes.issubset(valid_nodes_set)
    results.append(
        ValidationCheckResult(
            "valid_node_ids_only",
            nodes_ok,
            f"observed={sorted(observed_nodes)}, allowed={sorted(valid_nodes_set)}",
        )
    )

    # 9. Zero event overlap across partitions
    part_events = {p: set(df["event_id"].unique().tolist()) for p, df in partitions.items()}
    names = list(part_events.keys())
    overlaps = []
    for i in range(len(names)):
        for j in range(i + 1, len(names)):
            inter = part_events[names[i]] & part_events[names[j]]
            if inter:
                overlaps.append(f"{names[i]}&{names[j]}:{len(inter)}")
    results.append(
        ValidationCheckResult(
            "zero_event_overlap_across_partitions",
            len(overlaps) == 0,
            "none" if not overlaps else ", ".join(overlaps),
        )
    )

    # 10. Causal rainfall monotonicity & no target names in FEATURE_COLUMNS
    leak_cols = [c for c in FEATURE_COLUMNS if "ttf" in c or "crossing" in c or "future" in c]
    r_sub = combined.dropna(subset=["rain_cum_120m_mm"])
    rain_mono_ok = bool(
        (r_sub["rain_cum_120m_mm"] + 1e-9 >= r_sub["rain_cum_60m_mm"]).all()
        and (r_sub["rain_cum_60m_mm"] + 1e-9 >= r_sub["rain_cum_30m_mm"]).all()
        and (r_sub["rain_cum_30m_mm"] + 1e-9 >= r_sub["rain_cum_15m_mm"]).all()
    )
    results.append(
        ValidationCheckResult(
            "no_future_leakage_sanity",
            len(leak_cols) == 0 and rain_mono_ok,
            f"leaky_feature_names={leak_cols}, causal_rain_monotonic={rain_mono_ok}",
        )
    )

    return results
