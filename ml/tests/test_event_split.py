"""Unit tests for ml/src/event_split.py."""

import pandas as pd

from ml.src.event_split import compute_event_strata, stratified_event_split


def test_stratified_event_split_zero_overlap_and_deterministic() -> None:
    rows = []
    for i in range(1, 98):
        if i <= 4:
            rows.append({"event_id": f"event_{i}", "total_crossing_nodes": 5, "node_6_crossed": True})
        elif i <= 35:
            rows.append({"event_id": f"event_{i}", "total_crossing_nodes": 3, "node_6_crossed": False})
        else:
            rows.append({"event_id": f"event_{i}", "total_crossing_nodes": 0, "node_6_crossed": False})

    summary = pd.DataFrame(rows)
    strata = compute_event_strata(summary)
    res1 = stratified_event_split(strata, seed=42)
    res2 = stratified_event_split(strata, seed=42)

    assert res1.train_events == res2.train_events
    assert res1.validation_events == res2.validation_events
    assert res1.test_events == res2.test_events

    t, v, te = set(res1.train_events), set(res1.validation_events), set(res1.test_events)
    assert len(t) + len(v) + len(te) == 97
    assert len(t & v) == 0
    assert len(t & te) == 0
    assert len(v & te) == 0

    # Rare node_6 crossing events (1..4) must appear in all 3 partitions
    rare = {f"event_{i}" for i in range(1, 5)}
    assert len(t & rare) == 2
    assert len(v & rare) == 1
    assert len(te & rare) == 1
