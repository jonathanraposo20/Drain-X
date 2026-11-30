# DRAIN-X Phase 9.5 — Model and Artifact Integrity Report

**Date:** 2026-11-27

## 1. Protected Artifact SHA-256 Comparison (Phase 9.0 vs. Phase 9.5)

| Artifact Key | SHA-256 Match vs. Phase 9.0 & Phase 6 |
|---|---|
| `p55_classifier` (`ml/models/phase_5_5/selected/classifier.joblib`) | `True` |
| `p55_regressor` (`ml/models/phase_5_5/selected/regressor.joblib`) | `True` |
| `p55_inference_config` (`ml/models/phase_5_5/selected/inference_config.json`) | `True` |
| `p4_classifier` (`ml/models/selected/classifier.joblib`) | `True` |
| `p4_regressor` (`ml/models/selected/regressor.joblib`) | `True` |
| `test_classification_csv` (`ml/processed/test/classification_dataset.csv`) | `True` |
| `test_regression_csv` (`ml/processed/test/regression_ttf_dataset.csv`) | `True` |

## 2. Configuration & Protected Systems Verification

- **38-Feature Schema & Order:** Unchanged (`test_3_and_4_exact_38_feature_schema_and_ordering` passed).
- **Frozen Model Configuration:** `rf_d8_l10`, `thr=0.30`, `k=1`, `hist_gb_log1p_target`, `[5.0, 120.0]` min clipping, Node 6 `ADVISORY_ONLY` — all unchanged.
- **Untouched Systems:** `backend/app/services/prediction_engine.py`, `firmware/`, `database/`, and actuator/pump logic remain completely untouched (`git diff --name-only` shows only Phase 7 & Phase 9 files).
