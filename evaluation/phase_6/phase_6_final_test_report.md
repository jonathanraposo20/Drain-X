# DRAIN-X Standalone ML Flood Time-to-Threshold Predictor — Phase 6 Final Locked Test Report

---

## 1. Executive Summary

The frozen Phase 5.5 ML configuration (`rf_d8_l10` classifier at `thr=0.30`, `k=1`, uncalibrated; `hist_gb_log1p_target` regressor clipped to `[5, 120]` min) was evaluated **once** on the previously locked 15-event test partition (`15,393` classification rows; `504` positive regression rows). All integrity checks and before/after SHA-256 hashes passed. Relative to the Phase 4 baseline (`thr=0.15`), Phase 5.5 reduced non-crossing false-alarm series from `59.3%` (`32/54`) to **`37.0%` (`20/54`)**, increased classification precision (`0.2561 -> 0.3107`) and PR-AUC (`0.2358 -> 0.2489`), preserved **`14/21` (`66.7%`) `>= 30`-minute early warnings** (`14/20` = `70.0%` on normal nodes `2, 9, 10, 11`), and reduced urgent `5–30` min TTF MAE (`20.79 -> 15.01` min). Because all data come from synthetic `UrbanFloodBench Model_01` and `37.0%` false-alarm series + regression-to-the-mean persist, the final decision is **CONDITIONAL EXPERIMENTAL INTEGRATION** (advisory demonstration only, separate from the DRAIN-X TTC engine).

---

## 2. Scope and Evaluation Rules

- **Strict Evaluation-Only:** Zero retraining, threshold tuning, recalibration, or feature changes were performed.
- **Separate Systems:** This standalone ML predictor (`UrbanFloodBench Model_01`) is evaluated independently of the existing DRAIN-X physics-based TTC engine, backend, frontend, and ESP32 firmware.

---

## 3. Frozen Configuration Verification

- **Classifier:** `RandomForestClassifier` (`rf_d8_l10`, `n_estimators=300`, `max_depth=8`, `min_samples_leaf=10`), uncalibrated serving score, threshold `0.30`, temporal persistence `k = 1`.
- **Regressor:** `TransformedTargetRegressor(HistGradientBoostingRegressor)` with `log1p(ttf - 5)` / `expm1(z) + 5`, clipped `[5.0, 120.0]` min.
- **Schema & Node Policy:** Exact 38 causal SI features; Normal evaluation `[2, 9, 10, 11]`; Advisory-only `[6]`.

---

## 4. Dataset and Locked Test Partition Integrity

Full details in [locked_test_integrity_report.md](locked_test_integrity_report.md) and [artifact_hashes_before_after.csv](artifact_hashes_before_after.csv).
- `67` train / `15` validation / `15` test events (`97` total, `0` overlap).
- Test classification: `15,393` rows (`504` positives / `3.27%`, `14,889` negatives). Test regression: `504` rows.
- All 7 before-and-after SHA-256 hashes matched identically.

---

## 5. Classifier Results (Locked Test, `thr = 0.30`, `k = 1`)

Full table in [classifier_test_metrics.csv](classifier_test_metrics.csv); plots: [01_precision_recall_curve.png](plots/01_precision_recall_curve.png), [02_roc_curve.png](plots/02_roc_curve.png), [03_reliability_diagram.png](plots/03_reliability_diagram.png), [04_confusion_matrix.png](plots/04_confusion_matrix.png).

- `TP = 128`, `FP = 284`, `TN = 14,605`, `FN = 376`
- `Accuracy = 0.9571` *(not main metric due to 3.27% imbalance)*, `Precision = 0.3107`, `Recall = 0.2540`, `F1 = 0.2795`, `Specificity = 0.9809`, `FPR = 0.0191`, `FNR = 0.7460`
- `PR-AUC (Average Precision) = 0.2489`, `ROC-AUC = 0.8815`, `Brier Score = 0.0303`, `ECE (10-bin) = 0.0155`
- Raw classifier scores are **not** calibrated real-world flood probabilities.

---

## 6. Event-Node Early-Warning Results (In-Horizon `<= 120` min)

Full series table in [event_node_early_warning_results.csv](event_node_early_warning_results.csv) and [05_lead_time_distribution.png](plots/05_lead_time_distribution.png).

- **In-Horizon Detection Rate:** `20/21` (`95.2%`) overall; **`20/20` (`100.0%`)** on normal nodes `2, 9, 10, 11` (`1` missed series: `event_79 / Node 6`).
- **Useful Warning Rates (of 21 crossing series):** `>= 15m`: `17/21` (`81.0%`), **`>= 30m`: `14/21` (`66.7%`)**, `>= 60m`: `4/21` (`19.0%`), `>= 90m`: `2/21` (`9.5%`).
- **Valid Lead Time Distribution:** Min `10.0` min, Median `35.0` min, Mean `42.5` min, Max `120.0` min.
- **Late / Out-of-Horizon:** `0` post-crossing warnings counted; `4` series (`event_10` nodes 9 & 10, `event_36` node 10, `event_61` node 11) also had `28` pre-horizon (`> 120` min) warning observations, which were excluded from valid horizon lead times.

---

## 7. False-Alarm Analysis

Full table in [event_node_false_alarm_results.csv](event_node_false_alarm_results.csv) and [06_false_alarm_by_node.png](plots/06_false_alarm_by_node.png).

- **Non-Crossing Series:** `20/54` (`37.0%`) triggered at least one warning (`1.33` false-alarm series per test event; `284` total false-warning observations across all test series).
- **By Event:** `4/9` non-crossing events (`event_22`, `event_31`, `event_53`, `event_60`) produced false alarms (`4` nodes each); `5/9` non-crossing events (`event_12`, `event_13`, `event_30`, `event_72`, `event_96`) had **zero** false alarms.
- **By Node:** Node 2 (`5/10`), Node 6 (`0/14`), Node 9 (`5/10`), Node 10 (`4/9`), Node 11 (`6/11`).

---

## 8. Regressor Results (`hist_gb_log1p_target`, Clipped `[5, 120]` min)

Full tables in [regression_test_metrics.csv](regression_test_metrics.csv) and [regression_error_by_ttf_range.csv](regression_error_by_ttf_range.csv); plots: [07_regression_pred_vs_actual.png](plots/07_regression_pred_vs_actual.png), [08_regression_residuals.png](plots/08_regression_residuals.png), [09_regression_error_by_ttf_range.png](plots/09_regression_error_by_ttf_range.png).

- **Overall (`n=504`):** `MAE = 19.75` min, `RMSE = 27.11` min, `Median AE = 14.04` min, `R² = 0.3863`, `Mean Signed Error = -3.79` min.
- **By Actual TTF Range (`Pred - Actual`):**
  - `5–30` min (`n=126`): `MAE = 15.01`, `RMSE = 23.18`, `MedAE = 7.25`, `Bias = +13.47` min *(predicts too late)*
  - `30–60` min (`n=126`): `MAE = 17.85`, `RMSE = 20.65`, `MedAE = 17.29`, `Bias = +13.11` min *(predicts too late)*
  - `60–90` min (`n=126`): `MAE = 11.82`, `RMSE = 17.34`, `MedAE = 7.50`, `Bias = -7.41` min
  - `90–120` min (`n=126`): `MAE = 34.34`, `RMSE = 40.94`, `MedAE = 27.71`, `Bias = -34.34` min *(predicts too early)*

---

## 9. Per-Node Reliability

Full table in [per_node_reliability.csv](per_node_reliability.csv).

| Node | Status | Crossing Events | Pos Rows | PR-AUC | Precision | Recall | `>=30m` Rate | FA Series Rate | Reg MAE | Reg Bias |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `2` | Normal | 5 | 120 | 0.2811 | 0.3689 | 0.3167 | 4/5 (`80.0%`) | 5/10 (`50.0%`) | 18.36 | -2.91 |
| **`6`** | **Advisory-only** | **1** | **24** | **0.1037** | **0.0000** | **0.0000** | **0/1 (`0.0%`)** | **0/14 (`0.0%`)** | **21.28** | **+0.79** |
| `9` | Normal | 5 | 120 | 0.2097 | 0.2647 | 0.2250 | 3/5 (`60.0%`) | 5/10 (`50.0%`) | 18.01 | +0.26 |
| `10` | Normal | 6 | 144 | 0.2664 | 0.3366 | 0.2361 | 4/6 (`66.7%`) | 4/9 (`44.4%`) | 20.02 | -4.47 |
| `11` | Normal | 4 | 96 | 0.2637 | 0.2736 | 0.3021 | 3/4 (`75.0%`) | 6/11 (`54.5%`) | 22.89 | -10.09 |

---

## 10. Phase 4 vs. Phase 5.5 Comparison

Full table in [phase_4_vs_phase_5_5_comparison.csv](phase_4_vs_phase_5_5_comparison.csv) and [10_phase4_vs_phase55_comparison.png](plots/10_phase4_vs_phase55_comparison.png). Comparison uses each model's previously locked operating threshold (`0.15` for Phase 4; `0.30` for Phase 5.5).

- **Gains:** False-alarm series rate `-22.2` pp (`59.3% -> 37.0%`), row precision `+5.5` pp (`0.2561 -> 0.3107`), PR-AUC `+0.0131` (`0.2358 -> 0.2489`), urgent `5–30` min MAE `-5.78` min (`20.79 -> 15.01`), overall MAE `-1.26` min (`21.02 -> 19.75`).
- **Trade-offs:** In-horizon detection dropped by 1 series (`21/21 -> 20/21`, solely Node 6), `90–120` min underestimation widened (`-28.59 -> -34.34` min), and `>= 30`-min lead-time rate remained `66.7%` (`14/21`).

---

## 11. Generalization Limitations

The `15` test events are the independent statistical units (row-level observations are temporally autocorrelated). Because `15` events (and `6` crossing events) is too small for stable bootstrap confidence intervals and all data originate from a single synthetic network (`Model_01`) with uniform rainfall, **no real-world, hardware, or cross-network generalization is claimed**.

---

## 12. Technical Integrity Assessment

**PASS** — All frozen artifacts, 38-feature schema, transformations, `[5, 120]` clipping, `0.30` threshold, `k=1` persistence, and before/after SHA-256 hashes verified cleanly.

---

## 13. Deployment Suitability Assessment & 14. Final Decision

**CONDITIONAL EXPERIMENTAL INTEGRATION** (see [phase_6_acceptance_decision.md](phase_6_acceptance_decision.md)) — Suitable only as a clearly labelled, non-operational advisory demonstration using coarse TTF bands, uncalibrated advisory scores, and Node 6 restricted to advisory-only.

---

## 15. Reproducibility Instructions

```powershell
c:\Drain-X\ml\.venv\Scripts\python.exe -m ml.src.evaluate_phase6_locked_test
c:\Drain-X\ml\.venv\Scripts\python.exe -m pytest ml/tests -q
```

---

## 16. Artifact and Report Index (`evaluation/phase_6/`)

- Reports: [phase_6_final_test_report.md](phase_6_final_test_report.md), [locked_test_integrity_report.md](locked_test_integrity_report.md), [phase_6_acceptance_decision.md](phase_6_acceptance_decision.md)
- Tables: [classifier_test_metrics.csv](classifier_test_metrics.csv), [event_node_early_warning_results.csv](event_node_early_warning_results.csv), [event_node_false_alarm_results.csv](event_node_false_alarm_results.csv), [regression_test_metrics.csv](regression_test_metrics.csv), [regression_error_by_ttf_range.csv](regression_error_by_ttf_range.csv), [per_node_reliability.csv](per_node_reliability.csv), [phase_4_vs_phase_5_5_comparison.csv](phase_4_vs_phase_5_5_comparison.csv), [test_event_summary.csv](test_event_summary.csv), [artifact_hashes_before_after.csv](artifact_hashes_before_after.csv)
- Plots: `evaluation/phase_6/plots/01_precision_recall_curve.png` through `10_phase4_vs_phase55_comparison.png`.
