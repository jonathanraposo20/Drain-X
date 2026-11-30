# Phase 11 — Regression & Integrity Report

**Date:** 2026-11-27

## 1. Protected Artifact SHA-256 Verification
All 7 protected files in `evaluation/phase_6/artifact_hashes_before_after.csv` (`p55_classifier`, `p55_regressor`, `p55_inference_config`, `p4_classifier`, `p4_regressor`, `test_classification_csv`, `test_regression_csv`) matched `True`.

## 2. Frozen Configuration & Isolation Confirmed
- **Frozen Model:** `rf_d8_l10`, `thr=0.30`, `k=1`, `hist_gb_log1p_target`, `[5.0, 120.0]` min clipping, 38-feature schema, Node 6 `ADVISORY_ONLY`, and risk bands (`URGENT`, `HIGH`, `MODERATE`, `LOW`, `NO_VALID_WARNING`, `ALREADY_SURCHARGED`) remain unchanged.
- **Untouched Systems:** `backend/app/services/prediction_engine.py`, `firmware/`, `database/`, `auth/` security behavior, and actuator/pump logic remain untouched.
