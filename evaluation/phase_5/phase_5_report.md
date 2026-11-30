# DRAIN-X ML Flood Predictor — Phase 5: Deep Model Evaluation & Audit Report

**Phase:** 5 — Independent Deep Model Evaluation & Final Selection Review  
**Scope:** Strictly read-only audit of Phase 4 trained artifacts and untouched `validation` / `test` partitions  
**Prediction Horizon:** `120.0` minutes (`24` steps at `5.0`-minute resolution)  
**Target Threshold:** `water_level_m >= surface_elevation_m` on candidate 1D nodes `2, 6, 9, 10, 11`

---

## 1. Executive Audit Summary

An independent recomputation of all classification, early-warning, regression, calibration, per-node, and event-level metrics confirms the numerical accuracy of the Phase 4 aggregate scores, **but reveals critical operational limitations** that were masked by aggregate metrics:

1. **Row-level vs. Series-level Warning Reality:** While `random_forest_default` (`thr=0.15`) flags at least one observation prior to surcharge on `21/21` (`100.0%`) test crossing `(event, node)` series, **only `14/21` (`66.7%`) receive a warning at least 30 minutes before surcharge**, and **only `6/21` (`28.6%`) receive a warning at least 60 minutes before surcharge**. In `event_79`, `0/5` crossing nodes received a warning `>= 30` minutes early (`10–20` min lead time only).
2. **High Series-Level False-Alarm Burden:** At `thr=0.15`, `32/54` (`59.3%`) of non-crossing test `(event, node)` series trigger at least one false alarm (`2.13` false-alarm series per rainfall event; `456` false-warning observations across `6/9` non-crossing events and `5/6` crossing events).
3. **Uncalibrated High-Probability Region:** Although overall test Brier score (`0.0307`) and 10-bin ECE (`0.0142`) appear low due to `91.1%` of samples falling in `[0.00, 0.10)`, predicted probabilities `>= 0.30` are **severely overconfident** (e.g., `[0.80, 0.90)` has mean predicted `0.847` vs. observed positive rate `0.292`). Raw probabilities must **not** be displayed to users as verified flood probabilities.
4. **Severe Regression-to-the-Mean:** `hist_gb_regressor` achieves test `MAE = 21.02` min (`R² = 0.3616`), but systematically predicts **too late** for urgent short-TTF observations (`5–30` min: `+20.20` min mean bias) and **too early** for long-TTF observations (`90–120` min: `-28.59` min mean bias).
5. **Rare-Node Weakness (Node 6):** Node 6 has only `1` crossing event (`24` positives) in test (`24` in validation, `48` in train), yielding `0.1758` test PR-AUC, `0.1667` recall, and `0/1` (`0.0%`) useful `>= 30`-min warnings.

---

## 2. Saved Model Artifact Verification

All artifacts in `ml/models/selected/`, `ml/configs/training_config.yaml`, and `evaluation/phase_4/` were inspected without modification:

| Artifact | Verification Result | Notes |
| --- | --- | --- |
| `ml/models/selected/classifier.joblib` | **PASS** | Loads cleanly as `sklearn.pipeline.Pipeline(['preprocess', 'model'])` (`RandomForestClassifier`). |
| `ml/models/selected/regressor.joblib` | **PASS (with wrapper caveat)** | Loads cleanly as `sklearn.pipeline.Pipeline(['preprocess', 'model'])` (`HistGradientBoostingRegressor`). |
| `ml/models/selected/classifier_metadata.json` | **PASS** | Version `1.0.0`, `num_features=38`, `selected_threshold=0.15`, `training_timestamp_utc=2026-11-27T01:53:45.371382+00:00`. |
| `ml/models/selected/regressor_metadata.json` | **PASS** | Version `1.0.0`, `num_features=38`, `clip_bounds_minutes=[5.0, 120.0]`, `training_timestamp_utc=2026-11-27T01:58:42.004296+00:00`. |
| Feature Schema & Ordering | **PASS** | `classifier.feature_names_in_` and `regressor.feature_names_in_` match `evaluation/phase_3/feature_dictionary.csv` (38 features) in exact order. |
| Preprocessing | **PASS** | `SimpleImputer(strategy="median")` is embedded inside each pipeline's `'preprocess'` step. |
| Regression Bounds `[5, 120]` | **EXTERNALIZED** | Clipping `[5.0, 120.0]` is recorded in metadata and applied externally in `clip_ttf_predictions(...)`, **not** inside `regressor.joblib`. Raw test outputs ranged `[7.958, 102.164]` min (`0` out-of-bounds on test), but an inference wrapper must still enforce `[5.0, 120.0]` clipping. |
| Phase 4 CSV Consistency | **PASS** | `classification_comparison.csv` and `regression_comparison.csv` match independent recomputation to full floating-point precision. |

---

## 3. Classification Evaluation (Untouched Test Partition)

All metrics below were independently recomputed on `ml/processed/test/classification_dataset.csv` (`15,393` rows: `504` positives / `3.27%`, `14,889` negatives). Threshold `0.15` was locked on `validation` only (`F2 = 0.3221` subject to `precision >= 0.30`); **no threshold re-tuning was performed on test**.

### 3.1 Test Threshold Comparison (`random_forest_default`)

| Threshold | TP | FP | TN | FN | Precision | Recall | F1 | FNR | FPR |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `0.05` | 405 | 2,211 | 12,678 | 99 | 0.1548 | 0.8036 | 0.2596 | 0.1964 | 0.1485 |
| `0.10` | 270 | 1,104 | 13,785 | 234 | 0.1965 | 0.5357 | 0.2875 | 0.4643 | 0.0741 |
| **`0.15` (Selected)** | **157** | **456** | **14,433** | **347** | **0.2561** | **0.3115** | **0.2811** | **0.6885** | **0.0306** |
| `0.20` | 149 | 370 | 14,519 | 355 | 0.2871 | 0.2956 | 0.2913 | 0.7044 | 0.0249 |
| `0.30` | 126 | 290 | 14,599 | 378 | 0.3029 | 0.2500 | 0.2739 | 0.7500 | 0.0195 |
| `0.50` | 85 | 178 | 14,711 | 419 | 0.3232 | 0.1687 | 0.2216 | 0.8313 | 0.0120 |

- **Threshold-Independent Test Metrics (`random_forest_default`):** `PR-AUC = 0.2358` (vs. `0.3628` validation), `ROC-AUC = 0.8832` (vs. `0.9197` validation), `Brier Score = 0.0307` (vs. `0.0239` validation).
- **Confusion Matrix & PR Plots:** See [01_confusion_matrices.png](plots/01_confusion_matrices.png) and [02_precision_recall_curves.png](plots/02_precision_recall_curves.png).

### 3.2 Operational Trade-Off: False Warnings vs. Missed Surcharges

At `thr=0.15`, row-level FNR is `68.85%` (`347/504` positive 5-minute steps missed) and FPR is `3.06%` (`456/14,889` negative steps flagged). Lowering to `0.10` lifts row recall to `53.57%` (`>= 30`-min series warning rises from `14/21` to `18/21`), but more than doubles false-warning rows (`456 -> 1,104`) and pushes non-crossing false-alarm series from `32/54` to `42/54`. Raising to `0.20` cuts false-alarm series from `32/54` to `28/54` (`456 -> 370` FP rows) while keeping `21/21` series detection and `14/21` `>= 30`-min warnings. Raising to `0.30` causes a missed crossing series (`20/21`).

---

## 4. Event-Node Early-Warning Evaluation

### 4.1 Audit of Phase 4's "22/22 & 21/21" Metric

Inspection of `ml/src/evaluate_models.py` (lines 239–240) shows Phase 4 computed:
```python
series_actual = merged.groupby(["event_id", "node_id"])["will_cross_within_120min"].max()
series_pred = merged.groupby(["event_id", "node_id"])["pred_cross"].max()
```
This marks a crossing `(event_id, node_id)` series as "detected" if **any single observation** in the series has `pred_cross == 1`, regardless of whether:
- the warning occurred only `10` minutes before surcharge (too late for physical intervention), or
- the warning occurred *before* the 120-minute positive target window (`will_cross_within_120min == 0`, e.g., `475` minutes before crossing on `test/event_36/node_10`).

### 4.2 Independent Early-Warning Metrics (`thr=0.15`)

Full series-level tables: [event_node_detection.csv](event_node_detection.csv), [early_warning_lead_times.csv](early_warning_lead_times.csv), [false_alarm_analysis.csv](false_alarm_analysis.csv), [missed_event_analysis.csv](missed_event_analysis.csv), and [04_lead_time_distribution.png](plots/04_lead_time_distribution.png).

| Metric | Validation (`n=22` crossing, `53` non-crossing) | Test (`n=21` crossing, `54` non-crossing) |
| --- | --- | --- |
| **A. Event-Node Detection Rate** (any warning before crossing) | `22/22` (`100.0%`) | `21/21` (`100.0%`) |
| **B. Lead Time Distribution** (`crossing_time - first_warning_time`) | Min `10.0`, P25 `26.2`, Median `35.0`, Mean `69.5`, P75 `128.8`, Max `160.0` min | Min `10.0`, P25 `25.0`, Median `40.0`, Mean `78.6`, P75 `80.0`, Max `475.0` min |
| **C. Useful Warning `>= 15` min** | `19/22` (`86.4%`) | `18/21` (`85.7%`) |
| **C. Useful Warning `>= 30` min** | `16/22` (`72.7%`) | `14/21` (`66.7%`) |
| **C. Useful Warning `>= 60` min** | `8/22` (`36.4%`) | `6/21` (`28.6%`) |
| **C. Useful Warning `>= 90` min** | `8/22` (`36.4%`) | `5/21` (`23.8%`) |
| **D. False-Alarm Non-Crossing Series** | `26/53` (`49.1%`) | `32/54` (`59.3%`) |
| **D. False-Alarm Series per Rainfall Event** | `1.73` (`26 / 15` events) | `2.13` (`32 / 15` events) |
| **D. False-Warning Observations** (`y_true=0, pred=1`) | `270` rows | `456` rows |
| **D. False-Alarm Probability Distribution** | Min `0.1513`, Median `0.3434`, P90 `0.6819`, Max `0.9141` | Min `0.1508`, Median `0.3952`, P90 `0.8045`, Max `0.9460` |
| **E. Missed Crossing Series** | `0/22` (`0` rows in [missed_event_analysis.csv](missed_event_analysis.csv)) | `0/21` (`0` rows in [missed_event_analysis.csv](missed_event_analysis.csv)) |

**Critical Takeaway:** On test, `7/21` (`33.3%`) of crossing series receive their first warning `< 30` minutes before surcharge (`event_61` nodes 9 & 10 at `25` min; `event_79` nodes 2, 6, 9, 10, 11 at `10–20` min). Meanwhile, `59.3%` of non-crossing series trigger false alarms, with false-alarm probabilities reaching up to `0.9460`.

---

## 5. Regression Error Analysis (`hist_gb_regressor`)

Full breakdown in [regression_error_analysis.csv](regression_error_analysis.csv) and [05_regression_residuals.png](plots/05_regression_residuals.png).

### 5.1 Aggregate Validation vs. Test

| Partition | `n` | MAE (min) | RMSE (min) | Median AE (min) | R² | Signed Bias (`Pred - Actual`, min) |
| --- | --- | --- | --- | --- | --- | --- |
| Validation | 528 | 23.59 | 29.48 | 19.38 | 0.2747 | +2.19 |
| Test | 504 | 21.02 | 27.66 | 16.46 | 0.3616 | +1.78 |

### 5.2 Test Error by Actual TTF Range (Regression-to-the-Mean)

| Actual TTF Range | `n` | MAE (min) | RMSE (min) | Median AE (min) | R² (within bin) | Signed Bias (min) |
| --- | --- | --- | --- | --- | --- | --- |
| `5–30` min | 126 | 20.79 | 27.55 | 15.35 | -9.41 | **+20.20** (predicts too late) |
| `30–60` min | 126 | 20.91 | 24.45 | 20.65 | -7.20 | **+18.68** (predicts too late) |
| `60–90` min | 126 | 12.80 | 17.35 | 11.36 | -3.13 | **-3.18** |
| `90–120` min | 126 | 29.57 | 37.43 | 22.94 | -18.22 | **-28.59** (predicts too early) |

**Diagnosis:** The regression-to-the-mean effect is **systematic across the entire dataset**, not isolated to one event. Because predictions cluster near the middle of the `[5, 120]` range (`~50–75` min), the model understates urgency by `~20` minutes when surcharge is `5–30` minutes away, and under-estimates remaining time by `~29` minutes when surcharge is `90–120` minutes away. By node on test, Node 6 shows the largest positive bias (`+8.27` min), followed by Node 9 (`+5.10` min), Node 2 (`+2.89` min), Node 10 (`+0.46` min), and Node 11 (`-3.42` min).

---

## 6. Probability Calibration

Full bin table in [probability_calibration.csv](probability_calibration.csv) and [03_calibration_plot.png](plots/03_calibration_plot.png).

- **Validation:** `Brier = 0.02394`, 10-bin `ECE = 0.00952`
- **Test:** `Brier = 0.03072`, 10-bin `ECE = 0.01424`

| Test Probability Bin | `n_samples` | `n_positives` | Mean Predicted Prob | Observed Positive Rate | Abs Calibration Gap |
| --- | --- | --- | --- | --- | --- |
| `[0.00, 0.10)` | 14,019 | 234 | 0.0114 | 0.0167 | 0.0053 |
| `[0.10, 0.20)` | 855 | 121 | 0.1183 | 0.1415 | 0.0232 |
| `[0.20, 0.30)` | 103 | 23 | 0.2473 | 0.2233 | 0.0240 |
| `[0.30, 0.40)` | 85 | 20 | 0.3502 | 0.2353 | 0.1149 |
| `[0.40, 0.50)` | 68 | 21 | 0.4431 | 0.3088 | 0.1342 |
| `[0.50, 0.60)` | 71 | 22 | 0.5457 | 0.3099 | 0.2359 |
| `[0.60, 0.70)` | 53 | 13 | 0.6519 | 0.2453 | **0.4066** |
| `[0.70, 0.80)` | 53 | 13 | 0.7536 | 0.2453 | **0.5084** |
| `[0.80, 0.90)` | 48 | 14 | 0.8471 | 0.2917 | **0.5554** |
| `[0.90, 1.00]` | 38 | 23 | 0.9292 | 0.6053 | **0.3239** |

**Calibration Verdict:** Low overall ECE (`0.0142`) is an artifact of `91.1%` of test rows sitting in `[0.00, 0.10)`. Above `0.30`, the model is **strongly overconfident** (`0.847` predicted vs. `0.292` observed in `[0.80, 0.90)`). **Predicted probabilities must NOT be displayed to users as calibrated flood risk probabilities** without post-hoc calibration (e.g., isotonic/Platt scaling fitted on validation) or conversion to discrete warning tiers.

---

## 7. Node-Level Performance (Test Partition)

Full validation & test breakdown in [node_performance.csv](node_performance.csv) and [06_per_node_performance.png](plots/06_per_node_performance.png).

| Node | Crossing Events | Pos / Neg Samples | PR-AUC | Recall | Precision | F1 | Reg MAE (min) | Reg Bias (min) | Useful `>= 30m` Rate |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `2` | 5 | 120 / 2,864 | 0.2607 | 0.3417 | 0.2733 | 0.3037 | 19.69 | +2.89 | `4/5` (`80.0%`) |
| **`6`** | **1** | **24 / 3,409** | **0.1758** | **0.1667** | **0.2500** | **0.2000** | **22.34** | **+8.27** | **`0/1` (`0.0%`)** |
| `9` | 5 | 120 / 2,856 | 0.1962 | 0.2667 | 0.2222 | 0.2424 | 19.94 | +5.10 | `3/5` (`60.0%`) |
| `10` | 6 | 144 / 2,729 | 0.2487 | 0.2917 | 0.2857 | 0.2887 | 21.35 | +0.46 | `4/6` (`66.7%`) |
| `11` | 4 | 96 / 3,031 | 0.2644 | 0.3958 | 0.2436 | 0.3016 | 23.20 | -3.42 | `3/4` (`75.0%`) |

**Node 6 Assessment:** Node 6 only surcharges in `4` events across the entire 97-event dataset (`2` train, `1` validation, `1` test). On test (`event_79`), Node 6 received only a `20`-minute warning (`0%` `>= 30`-min rate), `0.1758` PR-AUC, and `+8.27` min regression bias. On validation, its PR-AUC was `0.0737` with `0.0833` recall. **Recommendation:** Do not silently drop Node 6 without project-owner sign-off; instead, either flag Node 6 predictions with a **low-confidence / sparse-training-support** warning in initial deployment or exclude Node 6 from autonomous actuator triggering while keeping it monitored.

---

## 8. Event-Level Generalization (15 Held-Out Test Events)

Full breakdown in [event_performance.csv](event_performance.csv) and [07_event_level_performance.png](plots/07_event_level_performance.png).

- **Crossing Events (`6/15`):** `event_10`, `event_36`, `event_61`, `event_63`, `event_66`, `event_79`.
  - **Useful `>= 30`-min warnings:** `5/6` crossing events have at least one node warned `>= 30` min early (`event_10`: `3/3`, `event_36`: `1/1`, `event_61`: `2/4`, `event_63`: `4/4`, `event_66`: `4/4`), while **`event_79` has `0/5` nodes warned `>= 30` min early** (worst classification/early-warning event, `recall = 0.1083`, `reg_MAE = 26.68` min, `bias = +11.29` min).
  - **Worst regression event:** `event_36` (`MAE = 28.32` min, `bias = -23.26` min; also `104` false-positive rows across non-crossing nodes and a `475`-min pre-horizon warning on node 10).
- **Non-Crossing Events (`9/15`):** `6/9` non-crossing events produced false alarms (`event_22`: `5/5` nodes, `79` FP rows; `event_31`: `4/5` nodes, `74` FP rows; `event_53`: `4/5` nodes, `71` FP rows; `event_60`: `4/5` nodes, `43` FP rows; `event_96`: `4/5` nodes, `26` FP rows; `event_72`: `3/5` nodes, `10` FP rows). Only `3/9` (`event_12`, `event_13`, `event_30`) had zero false alarms.
- **Autocorrelation & Synthetic Network Limitations:** Repeated 5-minute steps within a single storm event are strongly autocorrelated, so row-level sample counts (`15,393` rows) overstate effective statistical sample size (`15` independent storm events). Furthermore, all `97` events come from a single synthetic SWMM/2D network (`UrbanFloodBench Model_01`, Beaver Lake) with spatially uniform rainfall. Performance on physical DRAIN-X hardware or different drainage topologies is unverified and **not** claimed.
