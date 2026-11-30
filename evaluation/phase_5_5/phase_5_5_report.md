# DRAIN-X ML Flood Predictor — Phase 5.5: Targeted Model Refinement & Optimization Report

**Phase:** 5.5 — Controlled Model Refinement & Optimization  
**Data Scope:** **Training (`67` events) and Validation (`15` events) ONLY.**  
**Test Partition Lock:** **100% Enforced** — `ml/processed/test/*` was never read, evaluated, or used in any tuning, calibration, or selection step.

---

## A. Initial Audit

Recorded in [initial_audit.md](initial_audit.md). Both original Phase 4 selected models (`ml/models/selected/classifier.joblib` and `ml/models/selected/regressor.joblib`) and all 11 Phase 4 candidate models share the exact 38-feature causal SI schema from `evaluation/phase_3/feature_dictionary.csv`. Train (`80,076` rows, `2,064` positives) and validation (`17,133` rows, `528` positives) have `0` overlapping events.

---

## B. Original Model Baseline (Validation Partition)

- **Original Classifier (`orig_rf_d10_l5`, `thr=0.15`, `k=1`, uncalibrated):**
  - `Precision=0.3779`, `Recall=0.3106`, `F1=0.3410`, `PR-AUC=0.3628`, `ROC-AUC=0.9197`, `Brier=0.0239`.
  - In-horizon early warning: `22/22` (`100.0%`) crossing series detected, `16/22` (`72.7%`) warned `>= 30` min early, median lead time `35.0` min, `26/53` (`49.1%`) false-alarm non-crossing series.
- **Original Regressor (`orig_hist_gb`):**
  - `MAE=23.59` min, `RMSE=29.48` min, `Median AE=19.38` min, `R²=0.2747`, `Bias=+2.19` min (`+25.26` min on `5–30` min; `-24.32` min on `90–120` min).

---

## C. Classifier Experiments (Validation)

Full results in [classifier_refinement.csv](classifier_refinement.csv) and [01_pr_curve_comparison.png](plots/01_pr_curve_comparison.png).

| Model | Thr | Precision | Recall | F1 | PR-AUC | ROC-AUC | Brier | Det Rate | `>=30m` Rate | FA Series |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `rf_d8_l10` *(Best PR-AUC)* | 0.15 | 0.3833 | 0.3049 | 0.3397 | **0.3671** | 0.9187 | **0.0238** | 21/22 | 72.7% | 26/53 |
| `orig_rf_d10_l5` | 0.15 | 0.3779 | 0.3106 | 0.3410 | 0.3628 | 0.9197 | 0.0239 | 22/22 | 72.7% | 26/53 |
| `rf_d12_l5` | 0.15 | 0.3696 | 0.3087 | 0.3364 | 0.3615 | 0.9214 | 0.0240 | 22/22 | 72.7% | 27/53 |
| `hist_gb_lr005_l15` | 0.15 | 0.4209 | 0.3125 | 0.3587 | 0.3507 | **0.9219** | 0.0239 | 22/22 | 72.7% | 23/53 |
| `hist_gb_lr003_l31` | 0.15 | 0.3882 | 0.2992 | 0.3380 | 0.3481 | 0.9127 | 0.0242 | 22/22 | 72.7% | 26/53 |
| `rf_d10_l15_bal_sub` | 0.15 | 0.1270 | 0.8939 | 0.2224 | 0.3311 | 0.9114 | 0.0854 | 22/22 | 100.0% | 53/53 |
| `extra_trees_d10_l10` | 0.15 | **0.4416** | 0.3220 | **0.3724** | 0.3280 | 0.8809 | 0.0249 | 21/22 | 72.7% | **22/53** |
| `logreg_c01` | 0.15 | 0.4195 | 0.2765 | 0.3333 | 0.2679 | 0.7461 | 0.0259 | 22/22 | 68.2% | 24/53 |

`rf_d8_l10` (`max_depth=8, min_samples_leaf=10`) achieved the highest validation PR-AUC (`0.3671`) and lowest Brier score (`0.0238`).

---

## D. Threshold Comparison (Validation, `rf_d8_l10`, `k=1`)

Full sweep in [threshold_comparison.csv](threshold_comparison.csv) and [02_threshold_tradeoffs.png](plots/02_threshold_tradeoffs.png).

- `0.05`: `Prec=0.1692`, `Rec=0.8258`, `Det=22/22`, `>=30m=100.0%`, `FA_series=46/53 (86.8%)` — unacceptably noisy.
- `0.10`: `Prec=0.3589`, `Rec=0.3542`, `Det=22/22`, `>=30m=77.3%`, `FA_series=29/53 (54.7%)`.
- `0.15`: `Prec=0.3833`, `Rec=0.3049`, `Det=21/22`, `>=30m=72.7%`, `FA_series=26/53 (49.1%)`.
- `0.20`: `Prec=0.4255`, `Rec=0.2973`, `Det=21/22`, `>=30m=72.7%`, `FA_series=22/53 (41.5%)`.
- **`0.30` (Selected):** `Prec=0.4887`, `Rec=0.2860`, `Det=21/22 (95.5%)`, `>=30m=72.7%`, **`FA_series=19/53 (35.8%)`** — cuts false-alarm series by 27% relative to `0.15` without losing any `>=30`-min warnings!
- No single threshold is universally optimal; `0.30` balances false-alarm reduction against `>=30`-min lead time on validation.

---

## E. Temporal Persistence Experiments (Validation)

Full results in [persistence_comparison.csv](persistence_comparison.csv) and [03_persistence_comparison.png](plots/03_persistence_comparison.png).

Using `ml/src/temporal_persistence.py` (causal, resets across events/nodes/NaNs/gaps, never backdates):
- At `thr=0.30` on `rf_d8_l10`:
  - `k=1` (5 min): `Det=21/22`, `>=30m=72.7%`, `FA_series=19/53 (35.8%)`, median lead `35.0` min.
  - `k=2` (10 min): `Det=21/22`, `>=30m=63.6%`, `FA_series=18/53 (34.0%)`, median lead `30.0` min.
  - `k=3` (15 min): `Det=19/22`, `>=30m=36.4%`, `FA_series=17/53 (32.1%)`, median lead `25.0` min.
  - `k=4` (20 min): `Det=18/22`, `>=30m=31.8%`, `FA_series=16/53 (30.2%)`, median lead `20.0` min.
- **Finding:** Persistence (`k >= 2`) at `thr >= 0.15` reduces false-alarm series only modestly (`35.8% -> 30.2%`) while costing `5–15` minutes of critical lead time and dropping `>=30`-min warning rate from `72.7%` to `31.8%–63.6%`. Therefore, **`k=1` (single-step at `thr=0.30`)** is preferred over multi-step persistence at `0.30`.

---

## F. Early-Warning Results (Validation, In-Horizon `<= 120` min)

Full series table in [validation_early_warning.csv](validation_early_warning.csv) and [04_lead_time_distributions.png](plots/04_lead_time_distributions.png).
For `rf_d8_l10` (`thr=0.30, k=1`) on validation (`22` crossing series):
- **Detected in horizon:** `21/22` (`95.5%`; missed only `event_74 / Node 6`).
- **Useful warnings:** `>=15m`: `19/22` (`86.4%`), `>=30m`: `16/22` (`72.7%`), `>=60m`: `5/22` (`22.7%`), `>=90m`: `5/22` (`22.7%`).
- **Warnings `< 15m, < 30m, < 60m, < 90m` (of 22 crossing series):** `13.6%`, `27.3%`, `77.3%`, `77.3%`.

---

## G & H. Regression Experiments & Bias Analysis (Validation)

Full results in [regressor_refinement.csv](regressor_refinement.csv), [05_regression_residuals_comparison.png](plots/05_regression_residuals_comparison.png), and [06_ttf_range_bias.png](plots/06_ttf_range_bias.png).

| Model | MAE (min) | RMSE (min) | MedAE (min) | R² | Overall Bias | Bias `5–30m` | Bias `30–60m` | Bias `60–90m` | Bias `90–120m` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `hist_gb_log1p_target` | **22.20** | **29.21** | **18.17** | **0.2880** | -3.53 | **+18.83** | **+12.91** | -14.46 | -31.41 |
| `orig_hist_gb` | 23.59 | 29.48 | 19.38 | 0.2747 | +2.19 | +25.26 | +16.86 | **-9.04** | **-24.32** |
| `hist_gb_lr005_l31` | 23.68 | 30.29 | 18.53 | 0.2339 | +1.32 | +22.26 | +16.01 | -9.45 | -23.53 |
| `rf_reg_d10_l5` | 24.20 | 31.26 | 18.65 | 0.1841 | +2.19 | +24.63 | +16.92 | -8.66 | -24.15 |
| `hist_gb_l1_loss` | 24.27 | 30.88 | 20.45 | 0.2040 | +3.67 | +24.90 | +21.08 | -7.37 | -23.94 |
| `ridge_alpha10` | 26.25 | 31.95 | 23.21 | 0.1477 | +7.91 | +33.29 | +28.97 | -2.31 | -28.32 |

`hist_gb_log1p_target` (`log1p(ttf - 5)` target transform) improved overall validation MAE (`23.59 -> 22.20` min), RMSE (`29.48 -> 29.21` min), R² (`0.2747 -> 0.2880`), and reduced urgent `5–30` min late bias by `6.43` minutes (`+25.26 -> +18.83` min), at the cost of greater underestimation on `90–120` min (`-24.32 -> -31.41` min). Regression-to-the-mean persists across all models, so TTF outputs should be presented as **coarse risk bands**, not exact minute countdowns.

---

## I. Probability Calibration (Validation, Event-Grouped CV on Train)

Full results in [calibration_comparison.csv](calibration_comparison.csv) and [07_calibration_diagrams.png](plots/07_calibration_diagrams.png).

| Method | Brier Score | Log Loss | ECE (10-bin) | PR-AUC | ROC-AUC |
| --- | --- | --- | --- | --- | --- |
| `uncalibrated` | 0.02382 | 0.09023 | **0.00854** | 0.3671 | 0.9187 |
| `sigmoid` | 0.02516 | 0.10701 | 0.01000 | **0.3691** | **0.9232** |
| `isotonic` | **0.02381** | **0.08932** | 0.00876 | 0.3618 | 0.9222 |

Isotonic calibration slightly improved log loss (`0.09023 -> 0.08932`) and ROC-AUC (`0.9187 -> 0.9222`) with virtually identical Brier (`0.02381`), but slightly worse 10-bin ECE (`0.00876`) and PR-AUC (`0.3618`). Calibration remains insufficient to display outputs as real-world flood probabilities; outputs must be exposed internally as **uncalibrated/advisory model scores**.

---

## J. Node 6 Reliability

Full breakdown in [node_reliability.csv](node_reliability.csv) and [08_node_performance_comparison.png](plots/08_node_performance_comparison.png).
- Node 6 has only **`2` training crossing events** (`48` positives) and **`1` validation crossing event** (`24` positives vs. `3,644` negatives; `0.0632` val PR-AUC), compared to `18–23` training crossing events on Nodes `2, 9, 10, 11` (`0.2263–0.4274` val PR-AUC).
- At `thr=0.30`, `rf_d8_l10` misses Node 6's single validation crossing event (`event_74`), while still producing `4/14` false-alarm series on Node 6.
- **Recommendation:** Classify Node 6 as **advisory-only** (excluded from autonomous actuation until additional surcharge data exist; do not remove it from the project).

---

## K. Final Validation-Based Configuration Comparison (A–F)

Full table in [final_configuration_comparison.csv](final_configuration_comparison.csv).

- **Configuration E (`rf_d8_l10` + `hist_gb_log1p_target`, `thr=0.30`, `k=1`, uncalibrated)** is selected over A (`orig` baseline) and F (`isotonic`):
  - Cuts validation false-alarm series from `49.1%` (`26/53`) to **`35.8%` (`19/53`)**.
  - Boosts row precision from `0.3779` to **`0.4887`** (`PR-AUC 0.3628 -> 0.3671`).
  - Preserves **`72.7%` (`16/22`) `>= 30`-min useful warning rate** and `100%` (`21/21`) detection on normal nodes `2, 9, 10, 11`.
  - Improves validation regression MAE from `23.59` to **`22.20` min** and urgent `5–30` min bias from `+25.26` to **`+18.83` min**.
- Frozen in `ml/models/phase_5_5/selected/` (`classifier.joblib`, `regressor.joblib`, `calibrator.joblib`, `inference_config.json`).

---

## L. Model Limitations & M. Recommendation for Final Test Evaluation

- All results are from synthetic `UrbanFloodBench Model_01` (`train`/`validation` only); real-world generalization is unverified.
- Regression still exhibits regression-to-the-mean (`+18.83` min bias on `5–30` min; `-31.41` min on `90–120` min).
- **Ready for one-time locked test evaluation** upon project-owner approval, comparing Config A (Phase 4 baseline) vs. Config E (and Config F) on the untouched test partition.
