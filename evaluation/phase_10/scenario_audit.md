# Phase 10.2 — Predefined Scenario Audit

## 1. Preset Provenance & Values
- **Light Rain:** `event_35` (`train` partition), 24 x 5-min steps, 120-min total `27.686 mm`, peak `14.73 mm/hr`, editable.
- **Moderate Rain:** `event_23` (`train` partition), 24 x 5-min steps, 120-min total `44.958 mm`, peak `38.61 mm/hr`, editable.
- **Heavy Rain:** `event_59` (`train` partition), 24 x 5-min steps, 120-min total `76.708 mm`, peak `69.09 mm/hr`, editable.

## 2. Critical Finding (P1-01)
- Selecting a preset in `MLPredictor.tsx` (`handleSelectScenario`) **only** updates `rainfallSteps`.
- `waterLevelSteps`, `outgoingFlowSteps`, and `incomingFlowSteps` remain on hardcoded placeholder defaults (`DEFAULT_OUT_FLOW = [8..24.5] L/s`, `DEFAULT_IN_FLOW = [10..32] L/s`, rising `defaultWaterLevelsForNode`).
- In `Model_01` training data (`ml/processed/train/classification_dataset.csv`), Node 2 flows at peak accumulation are `241.11 L/s` (`event_35`, `label=0`), `217.66 L/s` (`event_23`, `label=0`), and `508.53 L/s` (`event_59`, `label=1`).
- Because the placeholder defaults have rising water level and positive net inflow (`+7.5 L/s`), live testing showed `Light Rain` (`event_35`) still predicting `HIGH (~54.9 min)`.
- **Recommendation:** Supply node-specific 7-step `water_level_history_m`, `outgoing_flow_history_lps`, and `incoming_flow_history_lps` extracted from the actual `train` events (`event_35`, `event_23`, `event_59`) alongside each rainfall preset, keeping all fields editable.
