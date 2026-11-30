# DRAIN-X ML Flood Predictor — Phase 3 Report

## A. Validated Nodes
All 5 candidate nodes (`2, 6, 9, 10, 11`) passed static and dynamic validation (0 excluded). See [node_validation_report.md](node_validation_report.md) for full attributes and edge connectivity.

## B. Target Generation
- **Threshold:** `water_level_m >= surface_elevation_m`
- **Horizon:** `H = 120` minutes (24 steps of 5 min)
- **Target formula:** `ttf_minutes = first_crossing_time_min - elapsed_minutes` for pre-surcharge observations with `0 < ttf_minutes <= 120`.
- **Classification label:** `will_cross_within_120min` (`1` if crossing occurs in `(0, 120]` min; `0` if full 120-min future window is observable without crossing).
- **Total raw `(event, node, timestep)` rows:** 135,155
- **Usable pre-surcharge rows:** 112,602 (Positives: 3,096, Negatives: 109,506)

### Observation Status Breakdown (All Raw Rows)
| censor_status | count |
| --- | --- |
| non_crossing_in_horizon | 109506 |
| post_first_crossing | 12743 |
| right_censored | 8544 |
| observed_crossing | 3096 |
| already_surcharged | 1266 |

### Positive Samples by Prediction Horizon Bucket
| ttf_minutes | positive_count |
| --- | --- |
| (0, 30] min | 774 |
| (30, 60] min | 774 |
| (60, 90] min | 774 |
| (90, 120] min | 774 |

## C. Feature Engineering
- **38 causal SI features** engineered using only `<= t` information (see [feature_dictionary.csv](feature_dictionary.csv)).
- Rainfall uniformity across all 5 coupled 2D cells and cell `0` was verified (`max_diff <= 1e-7`) on every event.
- Missing-history warm-up rows (`t < lookback`) retain `NaN` rather than backfilling from future values.

## D. Dataset Split
Stratified event-level split (seed `42`) preserving zero event overlap and rare `node 6` crossing representation across `train` (67 events), `validation` (15 events), and `test` (15 events). See [event_split_report.md](event_split_report.md).

| partition | events | total_samples | positives | negatives | pos_pct |
| --- | --- | --- | --- | --- | --- |
| train | 67 | 80076 | 2064 | 78012 | 2.58 |
| validation | 15 | 17133 | 528 | 16605 | 3.08 |
| test | 15 | 15393 | 504 | 14889 | 3.27 |

## E. Quality Checks
All **10/10** automated dataset validation checks passed (see [dataset_validation_report.md](dataset_validation_report.md)).

## F. Model Readiness
- **Readiness:** Processed `train`, `validation`, and `test` datasets are clean, leakage-free, unit-consistent (SI), and ready for Phase 4 baseline & ML model training.
- **Class imbalance note:** Positives represent ~2.5–3.0% of pre-surcharge observations; Phase 4 should use class weighting / PR-AUC / threshold tuning rather than uncalibrated accuracy.
- **Limitations:** `Model_01` uses 97 synthetic storms with spatially uniform rainfall and does not include `inlet_flow` or `velocity` columns.