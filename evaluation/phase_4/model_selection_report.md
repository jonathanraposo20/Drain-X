# DRAIN-X Phase 4 — Model Selection Report

## 1. Selected Models

- **Classification:** `random_forest_default` (`ml/models/selected/classifier.joblib`)
  - Hyperparameters: `n_estimators=300`, `max_depth=10`, `min_samples_leaf=5`, `random_state=42`
  - Preprocessing: `SimpleImputer(strategy="median")` (fitted on training data only)
  - Decision Threshold: `0.15` (tuned on validation data)
  - Validation Performance: PR-AUC = `0.3628`, ROC-AUC = `0.9197`, Brier = `0.0239`, F1 = `0.3410`, Recall = `0.3106`, Precision = `0.3779`
  - Test Performance: PR-AUC = `0.2358`, ROC-AUC = `0.8832`, Brier = `0.0307`, F1 = `0.2811`, Recall = `0.3115`, Precision = `0.2561`

- **Regression:** `hist_gb_regressor` (`ml/models/selected/regressor.joblib`)
  - Hyperparameters: `learning_rate=0.03`, `max_leaf_nodes=15`, `min_samples_leaf=10`, `l2_regularization=0.0`, `random_state=42`
  - Preprocessing: `SimpleImputer(strategy="median")` (fitted on training data only)
  - Inference Clipping: `[5.0, 120.0]` minutes
  - Validation Performance: MAE = `23.59` min, RMSE = `29.48` min, Median AE = `19.38` min, R² = `0.2747`
  - Test Performance: MAE = `21.02` min, RMSE = `27.66` min, Median AE = `16.46` min, R² = `0.3616`

## 2. Two-Stage End-to-End Evaluation

| Metric | Validation | Test |
| --- | --- | --- |
| Classification TP / FP / TN / FN | 164 / 270 / 16335 / 364 | 157 / 456 / 14433 / 347 |
| True-Positive TTF MAE (min) | 29.14 | 16.70 |
| True-Positive TTF RMSE (min) | 36.08 | 24.11 |
| Actual Crossing `(event, node)` Series | 22 | 21 |
| Detected Crossing `(event, node)` Series | **22 / 22 (100%)** | **21 / 21 (100%)** |
| False-Alarm `(event, node)` Series | 26 | 32 |
| Actual Crossing Events | 6 | 6 |
| Detected Crossing Events | **6 / 6 (100%)** | **6 / 6 (100%)** |
| False-Alarm Events | 5 | 6 |
| Unavailable Predictions (Invalid Input Check) | 0 | 0 |

## 3. Selection Justification

1. **Random Forest (`random_forest_default`)** achieved the highest validation PR-AUC (`0.3628`), ROC-AUC (`0.9197`), and lowest Brier score (`0.0239`), outperforming both logistic regression (`0.2720`) and class-weighted variants. With threshold `0.15`, it detected 100% of crossing events and crossing `(event, node)` series in both validation and test.
2. **HistGradientBoosting (`hist_gb_regressor`)** achieved the lowest validation MAE (`23.59` min) and highest validation R² (`0.2747`) among all regression candidates, with compact model size and fast inference.
3. **Important Caveat:** While every crossing `(event, node)` series was flagged before surcharge, sample-level recall is ~31% (warnings trigger closer to surcharge rather than 120 minutes out) and false-alarm series occur (`26` on validation, `32` on test). Regression TTF estimates should be treated as coarse situational guidance (`±17–29` min MAE) rather than exact countdowns.
