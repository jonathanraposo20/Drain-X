# DRAIN-X Phase 4 — Regression Report

**Task:** Predict `ttf_minutes` (Time-To-Flooding in minutes) on positive pre-surcharge observations (`0 < ttf_minutes <= 120`).  
**Selected Model:** `hist_gb_regressor` (`learning_rate=0.03`, `max_leaf_nodes=15`, `min_samples_leaf=10`, `l2_regularization=0.0`, `random_state=42`)  
**Inference Bounds:** Predictions clipped to `[5.0, 120.0]` minutes.

## 1. Validation vs. Test Comparison (All Candidates)

| Partition | Model | N | MAE (min) | RMSE (min) | Median AE (min) | R² | Mean Bias (min) | P10 Err (min) | P50 Err (min) | P90 Err (min) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| validation | `dummy_median` | 528 | 30.00 | 34.61 | 30.00 | 0.0000 | 0.00 | -47.50 | 0.00 | +47.50 |
| validation | `ridge_regression` | 528 | 26.09 | 31.41 | 23.69 | 0.1766 | +7.20 | -32.12 | +12.13 | +42.77 |
| validation | `random_forest_regressor` | 528 | 24.20 | 31.26 | 18.65 | 0.1841 | +2.19 | -44.01 | +5.89 | +37.81 |
| validation | `hist_gb_regressor` *(Selected)* | 528 | **23.59** | **29.48** | 19.38 | **0.2747** | +2.19 | -41.85 | +6.81 | +35.91 |
| test | `dummy_median` | 504 | 30.00 | 34.61 | 30.00 | 0.0000 | 0.00 | -47.50 | 0.00 | +47.50 |
| test | `ridge_regression` | 504 | 22.13 | 27.58 | 19.31 | 0.3648 | +7.52 | -26.19 | +8.72 | +38.73 |
| test | `random_forest_regressor` | 504 | 20.23 | 27.35 | 14.24 | 0.3757 | +1.92 | -33.53 | +3.88 | +35.82 |
| test | `hist_gb_regressor` *(Selected)* | 504 | 21.02 | 27.66 | 16.46 | 0.3616 | +1.78 | -34.05 | +5.77 | +34.95 |

## 2. Error Analysis by TTF Horizon Bucket

| Partition | TTF Range | N | MAE (min) | RMSE (min) | Median AE (min) | Mean Bias (Pred - Actual, min) | Systematic Behavior |
| --- | --- | --- | --- | --- | --- | --- | --- |
| validation | `(0, 30] min` | 132 | 25.29 | 30.45 | 23.66 | **+25.26** | Predicts too late |
| validation | `(30, 60] min` | 132 | 23.04 | 25.67 | 22.06 | **+16.86** | Predicts too late |
| validation | `(60, 90] min` | 132 | 20.20 | 26.02 | 14.30 | -9.04 | Mildly early |
| validation | `(90, 120] min` | 132 | 25.83 | 34.82 | 17.94 | **-24.32** | Predicts too early |
| test | `(0, 30] min` | 126 | 20.79 | 27.55 | 15.35 | **+20.20** | Predicts too late |
| test | `(30, 60] min` | 126 | 20.91 | 24.45 | 20.65 | **+18.68** | Predicts too late |
| test | `(60, 90] min` | 126 | 12.80 | 17.35 | 11.36 | -3.18 | Near unbiased |
| test | `(90, 120] min` | 126 | 29.57 | 37.43 | 22.94 | **-28.59** | Predicts too early |

**Key Diagnostic Finding:** The regressor exhibits strong regression-to-the-mean across the `[5, 120]` min horizon: it overestimates TTF (predicts too late) when surcharge is imminent (`<= 60` min) and underestimates TTF (predicts too early) near the `120`-min boundary (`(90, 120]` min). Standalone regression MAE (`21.02` min test) is substantially better than the `30.00` min baseline, but high variance remains (`RMSE = 27.66` min).

## 3. Plots

- [Predicted vs Actual TTF](plots/04_regression_pred_vs_actual.png)
- [Regression Residuals](plots/05_regression_residuals.png)
