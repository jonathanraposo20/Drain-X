"""Deterministic, stratified event-level splitting (zero event leakage)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List

import numpy as np
import pandas as pd


@dataclass(frozen=True)
class EventSplitResult:
    """Partition assignment of independent rainfall events."""

    train_events: List[str]
    validation_events: List[str]
    test_events: List[str]
    event_strata: Dict[str, str]
    seed: int


def _sort_event_ids(event_ids: List[str]) -> List[str]:
    return sorted(event_ids, key=lambda eid: int(eid.split("_")[1]) if "_" in eid else eid)


def compute_event_strata(event_summary_df: pd.DataFrame) -> Dict[str, str]:
    """Assign each event to a crossing-profile stratum for stratified splitting.

    Expects columns: ['event_id', 'total_crossing_nodes', 'node_6_crossed'].
    """
    strata: Dict[str, str] = {}
    for _, row in event_summary_df.iterrows():
        eid = str(row["event_id"])
        if bool(row.get("node_6_crossed", False)):
            strata[eid] = "stratum_2_node6_cross"
        elif int(row["total_crossing_nodes"]) > 0:
            strata[eid] = "stratum_1_other_cross"
        else:
            strata[eid] = "stratum_0_no_cross"
    return strata


def stratified_event_split(
    event_strata: Dict[str, str],
    train_ratio: float = 0.70,
    val_ratio: float = 0.15,
    test_ratio: float = 0.15,
    seed: int = 42,
) -> EventSplitResult:
    """Split event IDs into train, validation, and test partitions by stratum."""
    if abs((train_ratio + val_ratio + test_ratio) - 1.0) > 1e-6:
        raise ValueError("Split ratios must sum to 1.0")

    rng = np.random.default_rng(seed)
    by_stratum: Dict[str, List[str]] = {}
    for eid, st in sorted(event_strata.items()):
        by_stratum.setdefault(st, []).append(eid)

    train_events: List[str] = []
    val_events: List[str] = []
    test_events: List[str] = []

    for st in sorted(by_stratum.keys()):
        items = list(by_stratum[st])
        rng.shuffle(items)
        n = len(items)
        if n >= 3:
            n_val = max(1, int(round(n * val_ratio)))
            n_test = max(1, int(round(n * test_ratio)))
            n_train = n - n_val - n_test
            if n_train < 1:
                n_train = 1
                n_val = max(1, (n - n_train) // 2)
                n_test = n - n_train - n_val
        else:
            n_train = n
            n_val = 0
            n_test = 0

        train_events.extend(items[:n_train])
        val_events.extend(items[n_train : n_train + n_val])
        test_events.extend(items[n_train + n_val :])

    train_set = set(train_events)
    val_set = set(val_events)
    test_set = set(test_events)
    if (train_set & val_set) or (train_set & test_set) or (val_set & test_set):
        raise AssertionError("Event overlap detected across partitions")

    return EventSplitResult(
        train_events=_sort_event_ids(train_events),
        validation_events=_sort_event_ids(val_events),
        test_events=_sort_event_ids(test_events),
        event_strata=event_strata,
        seed=seed,
    )
