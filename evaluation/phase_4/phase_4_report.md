# DRAIN-X ML Flood Predictor — Phase 4 Final Report

**Phase:** 4 — Model Training, Comparison & Selection  
**Dataset:** UrbanFloodBench `Model_01` (Beaver Lake), 1D internal drainage manhole surcharge  
**Candidate Nodes:** `2, 6, 9, 10, 11` | **Threshold:** `water_level_m >= surface_elevation_m` | **Horizon:** `120` minutes  
**Status:** Complete — awaiting approval before Phase 5 (Model Evaluation Review & Final Model Selection).

---

## 1. Phase 3 Data Audit

Before any training, all Phase 3 source modules (`ml/src/*.py`), configurations (`ml/configs/*.yaml`), unit tests (`ml/tests/*.py`), and processed CSVs (`ml/processed/{train,validation,test}/`) were audited:

- **Schema & Features:** All 6 CSV files share an identical 47-column schema: 6 identifiers (`sample_id, event_id, node_id, timestep_idx, timestamp, elapsed_minutes`), 3 targets (`will_cross_within_120min, ttf_minutes, censor_status`), and 38 numeric causal SI features matching `evaluation/phase_3/feature_dictionary.csv`.
- **Target Integrity:**
  - `train`: 80,076 classification rows (`2,064` positives / `2.58%`, `78,012` negatives); `2,064` regression rows (`ttf_minutes` in `[5.0, 120.0]`, 0 nulls).
  - `validation`: 17,133 classification rows (`528` positives / `3.08%`, `16,605` negatives); `528` regression rows (`ttf_minutes` in `[5.0, 120.0]`, 0 nulls).
  - `test`: 15,393 classification rows (`504` positives / `3.27%`, `14,889` negatives); `504` regression rows (`ttf_minutes` in `[5.0, 120.0]`, 0 nulls).
  - Negative rows have `ttf_minutes = NaN` in all partitions; minimum `freeboard_m > 0` in all partitions (`0.0021` m train, `0.0370` m val, `0.0008` m test).
- **Event Partitions:** 67 train events, 15 validation events, 15 test events (97 total), with **zero event overlap** across partitions.
- **Node & Timestamp Preservation:** All 5 nodes (`[2, 6, 9, 10, 11]`) and non-null ISO timestamps are preserved.
- **Audit Observation:** Two static features (`base_area_m2`, `out_pipe_roughness`) have zero variance across the 5 nodes in `Model_01`. Causal lookback warm-up rows retain `NaN` in 15 temporal lookback columns (and in `rain_cum_120m_mm` on 187 positive regression rows). All 12 Phase 3 unit tests passed.

---

## 2. Candidate Models

- **Classification (`will_cross_within_120min`):**
  1. `dummy_prior` (`DummyClassifier(strategy="prior")`)
  2. `logistic_regression_default` & `logistic_regression_balanced` (`LogisticRegression`)
  3. `random_forest_default` & `random_forest_balanced` (`RandomForestClassifier`)
  4. `hist_gb_default` & `hist_gb_balanced` (`HistGradientBoostingClassifier`)
  *(Note: `xgboost` is not installed in `ml/.venv`; per instructions, no extra frameworks were installed.)*
- **Regression (`ttf_minutes`, positive TTF rows only):**
  1. `dummy_median` (`DummyRegressor(strategy="median")`)
  2. `ridge_regression` (`Ridge`)
  3. `random_forest_regressor` (`RandomForestRegressor`)
  4. `hist_gb_regressor` (`HistGradientBoostingRegressor`)

---

## 3. Training Methodology

- **Validation-Only Tuning:** All hyperparameters and classification decision thresholds were tuned strictly on the `validation` partition (`random_seed=42`). The `test` partition was held out until model selection was locked.
- **Imbalance Handling:** Compared unweighted training vs. `class_weight="balanced"` (or `balanced_subsample`) and swept validation probability thresholds `[0.05..0.90]`. No SMOTE or synthetic oversampling was used.
- **Regression Bounds:** All regression predictions are clipped to `[5.0, 120.0]` minutes at inference.

---

## 4. Preprocessing Methodology

Every candidate is wrapped in a reproducible `sklearn.pipeline.Pipeline` (`ml/src/model_comparison.py`):
- `SimpleImputer(strategy="median")` fitted **only on training data** to impute causal warm-up `NaN` values without future leakage.
- `StandardScaler()` applied only for linear models (`LogisticRegression`, `Ridge`), preserving pandas feature names (`set_output(transform="pandas")`).
- No target scaling; all 38 numeric features retained in schema.

---

## 5. Classification Comparison (Validation vs. Test)

Full results in [classification_comparison.csv](classification_comparison.csv) and [classification_report.md](classification_report.md).

| Partition | Model | Thr | Precision | Recall | F1 | PR-AUC | ROC-AUC | Brier |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| validation | `dummy_prior` | 0.50 | 0.0000 | 0.0000 | 0.0000 | 0.0308 | 0.5000 | 0.0299 |
| validation | `logistic_regression_default` | 0.10 | 0.3272 | 0.3049 | 0.3157 | 0.2720 | 0.7629 | 0.0258 |
| validation | `logistic_regression_balanced` | 0.80 | 0.3488 | 0.3125 | 0.3297 | 0.2697 | 0.7565 | 0.1436 |
| validation | `random_forest_default` *(Selected)* | 0.15 | 0.3779 | 0.3106 | 0.3410 | **0.3628** | **0.9197** | **0.0239** |
| validation | `random_forest_balanced` | 0.90 | 0.6341 | 0.1970 | 0.3006 | 0.3206 | 0.9021 | 0.0837 |
| validation | `hist_gb_default` | 0.15 | 0.4169 | 0.2992 | 0.3484 | 0.3543 | 0.9157 | 0.0247 |
| validation | `hist_gb_balanced` | 0.90 | 0.5018 | 0.2576 | 0.3404 | 0.3402 | 0.9185 | 0.0836 |
| test | `random_forest_default` *(Selected)* | 0.15 | 0.2561 | 0.3115 | 0.2811 | 0.2358 | 0.8832 | 0.0307 |
| test | `hist_gb_default` | 0.15 | 0.2378 | 0.2718 | 0.2537 | 0.2451 | 0.8743 | 0.0330 |

---

## 6. Regression Comparison (Validation vs. Test)

Full results in [regression_comparison.csv](regression_comparison.csv) and [regression_report.md](regression_report.md).

| Partition | Model | MAE (min) | RMSE (min) | Median AE (min) | R² | Mean Bias (min) |
| --- | --- | --- | --- | --- | --- | --- |
| validation | `dummy_median` | 30.00 | 34.61 | 30.00 | 0.0000 | 0.00 |
| validation | `ridge_regression` | 26.09 | 31.41 | 23.69 | 0.1766 | +7.20 |
| validation | `random_forest_regressor` | 24.20 | 31.26 | 18.65 | 0.1841 | +2.19 |
| validation | `hist_gb_regressor` *(Selected)* | **23.59** | **29.48** | 19.38 | **0.2747** | +2.19 |
| test | `dummy_median` | 30.00 | 34.61 | 30.00 | 0.0000 | 0.00 |
| test | `ridge_regression` | 22.13 | 27.58 | 19.31 | 0.3648 | +7.52 |
| test | `random_forest_regressor` | 20.23 | 27.35 | 14.24 | 0.3757 | +1.92 |
| test | `hist_gb_regressor` *(Selected)* | 21.02 | 27.66 | 16.46 | 0.3616 | +1.78 |

---

## 7. Validation Results (Two-Stage System)

- **Classification (`random_forest_default`, thr=`0.15`):** TP=`164`, FP=`270`, TN=`16,335`, FN=`364` (Precision=`0.3779`, Recall=`0.3106`, PR-AUC=`0.3628`, ROC-AUC=`0.9197`).
- **Two-Stage True-Positive TTF (`hist_gb_regressor`):** MAE=`29.14` min, RMSE=`36.08` min, R²=`0.0292`.
- **Series/Event Coverage:** `22/22` (100%) crossing `(event, node)` series detected; `6/6` (100%) crossing events detected; `26` false-alarm series across `5` false-alarm events.

---

## 8. Final Test Results (Two-Stage System)

- **Classification (`random_forest_default`, thr=`0.15`):** TP=`157`, FP=`456`, TN=`14,433`, FN=`347` (Precision=`0.2561`, Recall=`0.3115`, PR-AUC=`0.2358`, ROC-AUC=`0.8832`).
- **Two-Stage True-Positive TTF (`hist_gb_regressor`):** MAE=`16.70` min, RMSE=`24.11` min, R²=`0.0796`.
- **Series/Event Coverage:** `21/21` (100%) crossing `(event, node)` series detected; `6/6` (100%) crossing events detected; `32` false-alarm series across `6` false-alarm events.
- **Invalid Input Handling:** Verified via `two_stage_predict` unit tests (`status="unavailable"` when required hydraulic inputs are missing/NaN).

---

## 9. Per-Node Performance

Full breakdown in [node_level_evaluation.csv](node_level_evaluation.csv) and [06_per_node_performance.png](plots/06_per_node_performance.png).

| Partition | Node | Positives | Cls Precision | Cls Recall | Cls PR-AUC | Standalone Reg MAE (min) | Two-Stage TP MAE (min) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| validation | 2 | 144 | 0.4804 | 0.3403 | 0.4122 | 26.00 | 30.79 |
| validation | 6 | 24 | 0.1429 | 0.0833 | **0.0737** | 16.28 | 3.86 |
| validation | 9 | 144 | 0.4632 | 0.3056 | 0.3949 | 23.38 | 28.17 |
| validation | 10 | 144 | 0.4583 | 0.3056 | 0.4002 | 23.29 | 27.79 |
| validation | 11 | 72 | 0.1969 | 0.3472 | 0.2245 | 22.22 | 32.04 |
| test | 2 | 120 | 0.2733 | 0.3417 | 0.2607 | 19.69 | 12.49 |
| test | 6 | 24 | 0.2500 | 0.1667 | **0.1758** | 22.34 | 4.88 |
| test | 9 | 120 | 0.2222 | 0.2667 | 0.1962 | 19.94 | 15.28 |
| test | 10 | 144 | 0.2857 | 0.2917 | 0.2487 | 21.35 | 18.47 |
| test | 11 | 96 | 0.2436 | 0.3958 | 0.2644 | 23.20 | 21.75 |

**Node 6 Gap:** Node 6 rarely surcharges (48 train, 24 val, 24 test positives), causing substantially lower classification PR-AUC and recall than Nodes 2, 9, and 10.

---

## 10. Event-Level Performance

Full breakdown in [event_level_evaluation.csv](event_level_evaluation.csv) and [07_event_level_performance.png](plots/07_event_level_performance.png).

- **Event-Weighted Summary (Validation, 15 events / 6 positive):** Mean event recall = `0.3137`, mean event precision = `0.6470`, mean event PR-AUC = `0.6700`, mean FP on non-crossing events = `18.67`, mean event regression MAE = `24.64` min.
- **Event-Weighted Summary (Test, 15 events / 6 positive):** Mean event recall = `0.3294`, mean event precision = `0.6691`, mean event PR-AUC = `0.6392`, mean FP on non-crossing events = `33.67`, mean event regression MAE = `21.80` min.
- **Autocorrelation Limitation:** Repeated 5-minute observations from the same storm event are strongly temporally autocorrelated; sample-level metrics reflect both storm duration and warning timing, which is why event-level and series-level detection metrics are reported alongside sample-level scores.

---

## 11. Feature Importance & Hydrological Interpretation

Full table in [feature_importance.csv](feature_importance.csv), [classifier plot](plots/08_feature_importance_classifier.png), and [regressor plot](plots/09_feature_importance_regressor.png).

- **Top Classification Drivers (Validation Permutation PR-AUC Drop):** `wl_change_30m_m` (`0.0377`), `rain_intensity_mm_hr` (`0.0336`), `rain_inc_mm` (`0.0318`), `rain_cum_30m_mm` (`0.0120`), `rain_cum_60m_mm` (`0.0116`), `outgoing_flow_trend_30m_lps_per_min` (`0.0064`), `wl_accel_15m_m_per_min2` (`0.0063`).
- **Top Regression Drivers (Validation Permutation MAE Increase, min):** `rain_inc_mm` (`+4.74`), `rain_cum_120m_mm` (`+4.46`), `wl_accel_15m_m_per_min2` (`+1.30`), `rain_cum_30m_mm` (`+0.71`), `rain_cum_15m_mm` (`+0.49`).
- **Hydrological Meaning:** Rapid 30-minute water-level rise, current rainfall intensity, and cumulative storm volume reflect runoff loading into the 1D manhole, while water-level acceleration and outgoing pipe flow trends capture downstream surcharge/backwater constriction. Feature importance measures predictive association in `Model_01`, not causal proof.

---

## 12. Selected Models & Justification

- **Classifier:** `random_forest_default` (`thr=0.15`) — best validation PR-AUC (`0.3628`), ROC-AUC (`0.9197`), and calibration (`Brier=0.0239`), achieving 100% series-level detection on both validation and test.
- **Regressor:** `hist_gb_regressor` — lowest validation MAE (`23.59` min) and highest validation R² (`0.2747`).

---

## 13. Model Limitations

1. **Single-Network Training:** All data come from synthetic `Model_01` (Beaver Lake) with spatially uniform rainfall; models do not generalize to unseen drainage networks without retraining/calibration.
2. **Horizon Boundary & Regression-to-the-Mean:** Regression systematically predicts too late for `(0, 60]` min (`+18.7` to `+25.3` min bias) and too early for `(90, 120]` min (`-24.3` to `-28.6` min bias).
3. **False Alarms vs. Early Lead Time:** Threshold `0.15` catches 100% of crossing series, but generates false-alarm warnings on ~5–6 non-crossing events per 15-event split and achieves ~31% sample-level recall (mostly flagging closer to surcharge).
4. **Rare Node Sensitivity:** Node 6 has only 4 crossing events in the entire 97-event dataset, limiting per-node reliability.

---

## 14. Recommendations for Phase 5

1. Review whether threshold `0.15` (100% series detection, ~31% sample recall, ~26–38% precision) or a slightly higher threshold (`0.20`–`0.25`) better matches operational false-alarm tolerance.
2. Treat `hist_gb_regressor` TTF outputs as coarse bands rather than exact minute countdowns, and consider horizon-aware warning tiers (e.g., Watch vs. Warning) in Phase 5 review.
3. Keep existing DRAIN-X TTC engine, backend, firmware, and frontend untouched until Phase 5 sign-off.
