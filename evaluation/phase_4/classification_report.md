# DRAIN-X Phase 4 — Classification Report

**Task:** Predict `will_cross_within_120min` (1D internal manhole surcharge within 120 minutes).  
**Selected Model:** `random_forest_default` (`n_estimators=300`, `max_depth=10`, `min_samples_leaf=5`, `random_state=42`)  
**Selected Decision Threshold:** `0.15` (selected on validation data; test partition untouched during tuning/selection).

## 1. Validation vs. Test Comparison (All Candidates)

| Partition | Model | Threshold | Accuracy | Precision | Recall | F1 | F2 | PR-AUC | ROC-AUC | Brier | TP | FP | TN | FN |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| validation | `dummy_prior` | 0.50 | 0.9692 | 0.0000 | 0.0000 | 0.0000 | 0.0000 | 0.0308 | 0.5000 | 0.0299 | 0 | 0 | 16605 | 528 |
| validation | `logistic_regression_default` | 0.10 | 0.9593 | 0.3272 | 0.3049 | 0.3157 | 0.3091 | 0.2720 | 0.7629 | 0.0258 | 161 | 331 | 16274 | 367 |
| validation | `logistic_regression_balanced` | 0.80 | 0.9608 | 0.3488 | 0.3125 | 0.3297 | 0.3191 | 0.2697 | 0.7565 | 0.1436 | 165 | 308 | 16297 | 363 |
| validation | `random_forest_default` *(Selected)* | 0.15 | 0.9630 | 0.3779 | 0.3106 | 0.3410 | 0.3221 | **0.3628** | **0.9197** | **0.0239** | 164 | 270 | 16335 | 364 |
| validation | `random_forest_balanced` | 0.90 | 0.9718 | 0.6341 | 0.1970 | 0.3006 | 0.2285 | 0.3206 | 0.9021 | 0.0837 | 104 | 60 | 16545 | 424 |
| validation | `hist_gb_default` | 0.15 | 0.9655 | 0.4169 | 0.2992 | 0.3484 | 0.3171 | 0.3543 | 0.9157 | 0.0247 | 158 | 221 | 16384 | 370 |
| validation | `hist_gb_balanced` | 0.90 | 0.9692 | 0.5018 | 0.2576 | 0.3404 | 0.2854 | 0.3402 | 0.9185 | 0.0836 | 136 | 135 | 16470 | 392 |
| test | `dummy_prior` | 0.50 | 0.9673 | 0.0000 | 0.0000 | 0.0000 | 0.0000 | 0.0327 | 0.5000 | 0.0317 | 0 | 0 | 14889 | 504 |
| test | `logistic_regression_default` | 0.10 | 0.9447 | 0.2293 | 0.2917 | 0.2568 | 0.2766 | 0.2019 | 0.7501 | 0.0323 | 147 | 494 | 14395 | 357 |
| test | `logistic_regression_balanced` | 0.80 | 0.9446 | 0.2278 | 0.2897 | 0.2550 | 0.2747 | 0.1876 | 0.7423 | 0.1539 | 146 | 495 | 14394 | 358 |
| test | `random_forest_default` *(Selected)* | 0.15 | 0.9478 | 0.2561 | 0.3115 | 0.2811 | 0.2986 | 0.2358 | **0.8832** | **0.0307** | 157 | 456 | 14433 | 347 |
| test | `random_forest_balanced` | 0.90 | 0.9610 | 0.2818 | 0.1230 | 0.1713 | 0.1386 | 0.2270 | 0.8747 | 0.0980 | 62 | 158 | 14731 | 442 |
| test | `hist_gb_default` | 0.15 | 0.9476 | 0.2378 | 0.2718 | 0.2537 | 0.2643 | 0.2451 | 0.8743 | 0.0330 | 137 | 439 | 14450 | 367 |
| test | `hist_gb_balanced` | 0.90 | 0.9574 | 0.3061 | 0.2381 | 0.2679 | 0.2492 | 0.2425 | 0.8663 | 0.1022 | 120 | 272 | 14617 | 384 |

## 2. Class Imbalance & Threshold Rationale

- **Default vs. Balanced Weighting:** Across all three model families, `class_weight="balanced"` degraded validation PR-AUC (`0.3628 -> 0.3206` for Random Forest, `0.3543 -> 0.3402` for HistGradientBoosting, `0.2720 -> 0.2697` for Logistic Regression) and inflated Brier score (`0.0239 -> 0.0837` for RF). Unweighted training preserved well-calibrated low-base-rate probabilities, which were then tuned via the decision threshold.
- **Threshold Selection (`0.15`):** On validation data, `0.50` yielded high precision (`0.6236`) but missed 79.0% of positive timesteps (`recall = 0.2102`). Lowering the threshold to `0.15` maximized validation F2-score (`0.3221`) subject to `precision >= 0.30` (`precision = 0.3779`, `recall = 0.3106`), and achieved **100% detection of all crossing `(event, node)` series** (`22/22` on validation, `21/21` on test) prior to surcharge.
- **XGBoost Note:** `xgboost` is not installed in `ml/.venv`; per Phase 4 instructions, unnecessary frameworks were not installed.

## 3. Plots

- [Confusion Matrices](plots/01_confusion_matrices.png)
- [Precision-Recall Curves](plots/02_precision_recall_curves.png)
- [ROC Curves](plots/03_roc_curves.png)
