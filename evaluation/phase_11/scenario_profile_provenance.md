# Phase 11 — Scenario Profile Provenance (`Milestone 11.1`)

All predefined scenarios are derived exclusively from the **`train`** partition of `UrbanFloodBench Model_01` (`ml.src.data_loader.load_event_data` + `ml.src.feature_engineering.build_node_event_features`). Zero validation or locked Phase 6 test events were used.

## 1. Scenario Provenance Table

| Scenario | Event ID | Partition | Rainfall Window (24 x 5m) | Hydraulic Window (7 x 5m) | Total Rain (mm) | Peak 5-min (mm) | Peak Intensity (mm/hr) | Supported Nodes |
|---|---|---|---|---|---:|---:|---:|---|
| Light Rain | `event_35` | `train` | `ts = 253..276` | `ts = 270..276` | `27.686` | `1.2277` | `14.73` | `2, 6, 9, 10, 11` |
| Moderate Rain | `event_23` | `train` | `ts = 31..54` | `ts = 48..54` | `44.958` | `3.2173` | `38.61` | `2, 6, 9, 10, 11` |
| Heavy Rain | `event_59` | `train` | `ts = 40..63` | `ts = 57..63` | `76.708` | `5.7573` | `69.09` | `2, 6, 9, 10, 11` |

## 2. Node-Level Hydraulic Compatibility & Provenance Notes
- **Junction Nodes (`2`, `11`):** `in_pipe_count = 1`. Both `outgoing_flow_history_lps` and `incoming_flow_history_lps` (7 consecutive 5-min steps in `L/s`) are extracted directly from `Model_01`.
- **Start Nodes (`6`, `9`, `10`):** `in_pipe_count = 0`. `outgoing_flow_history_lps` (7 consecutive 5-min steps in `L/s`) is extracted directly from `Model_01`; `incoming_flow_history_lps` is `null` (structurally `0.0` in `feature_engineering.py`).
- **`event_59` (`Heavy Rain`) Note:** In `ml/processed/train/classification_dataset.csv`, Nodes `2, 9, 10, 11` were truncated at `ts = 47..49` after their initial surcharge spike. At `ts = 57..63` (aligned with the `76.708 mm` peak 120-min rainfall window `ts = 40..63`), the raw `Model_01` simulation (`load_event_data`) provides complete, consecutive, non-surcharged (`water_level_m < surface_elevation_m`) 7-step SI observations for all 5 nodes.
- **No Mixing / No Fabrication:** Every `(scenario, node)` profile uses consecutive 5-minute observations from the exact same `(event_id, node_id)`.
