# DRAIN-X Phase 8 — End-to-End ML Predictor Validation Report

**Validation Date:** 2026-11-27  
**Git Commit:** `f62bc4386211e66d47e56663c7c10576ee7dae0d`  
**Model Version:** `1.1.0-phase5.5` (`CONDITIONAL EXPERIMENTAL INTEGRATION`)

---

## 1. Executive Summary

End-to-end validation across Phases 8.0–8.10 verified that the isolated Phase 7 ML Predictor backend (`GET /api/v1/ml/metadata`, `POST /api/v1/ml/predict`), frozen Phase 5.5 model artifacts (`rf_d8_l10` @ `thr=0.30`, `k=1`; `hist_gb_log1p_target` clipped `[5, 120]` min), coarse risk-band boundaries, input validation, and React/TypeScript ML Predictor components (`MLPredictor.tsx`) operate accurately and remain strictly isolated from the DRAIN-X physics TTC engine, firmware, and actuator controls.

Two environment/packaging limitations were observed and documented without modifying application code:
1. **Unconfigured Supabase Env Vars Block Full-App Browser E2E:** When `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` are unset, `frontend/src/lib/supabase.ts` throws `Missing Supabase environment variables` at import time (`App.tsx -> AuthContext.tsx -> supabase.ts`), blocking live Playwright E2E navigation on `App.tsx` and 3 pre-existing GIS/Municipal Vitest suites.
2. **Docker CLI Unavailable & `backend/Dockerfile` Context:** `docker` CLI is not installed locally; `backend/Dockerfile` currently copies only `backend/` and must be updated to include `ml/models/phase_5_5/selected/` and `ml/src/refine_regressor.py` for standalone container builds.

---

## 2. Live API & Scenario Matrix Summary (`api_scenario_results.csv`)

All **16** live HTTP scenarios (`S01`–`S16`) against `http://127.0.0.1:8000/api/v1/ml/predict` and **5** unit/component scenarios (`S17`–`S21`) passed; `S22` (live browser refresh on `App.tsx`) was **BLOCKED** by missing Supabase env vars (though `MLPredictor.tsx` component rendering and Vitest suites passed).

### Representative Live API Responses
- **Normal Node 2 (`S01`, Moderate Rain preset):** `200 OK`, `threshold_status="BELOW_THRESHOLD"`, `risk_band="NO_VALID_WARNING"`, `advisory_classifier_score=0.2762`, `ttf_minutes=null`.
- **Normal Node 9 (`S02`, Moderate Rain preset):** `200 OK`, `threshold_status="WARNING_ACTIVE"`, `ttf_minutes=70.28`, `risk_band="MODERATE"`, `advisory_classifier_score=0.3439`.
- **Heavy Rain Node 2 (`S08`):** `200 OK`, `threshold_status="WARNING_ACTIVE"`, `ttf_minutes=30.1`, `risk_band="HIGH"`, `advisory_classifier_score=0.3221`.
- **Advisory-Only Node 6 (`S05`, Heavy Rain preset):** `200 OK`, `node_reliability_status="ADVISORY_ONLY"`, `risk_band="NO_VALID_WARNING"`, `advisory_classifier_score=0.1141`.
- **Already Surcharged (`S16`, `water_level_m >= surface_elevation_m`):** `200 OK`, `threshold_status="ALREADY_SURCHARGED"`, `risk_band="ALREADY_SURCHARGED"`, `ttf_minutes=null`.
- **Invalid / Missing History (`S09`–`S15`):** All rejected cleanly with HTTP `422`.

---

## 3. Prediction & Risk-Band Boundary Validation (`prediction_result_validation.csv`)

All **18** checks (`P01`–`P18`) passed, confirming frozen configuration (`rf_d8_l10`, `0.30`, `k=1`, `hist_gb_log1p_target`, `[5.0, 120.0]` min clipping) and exact boundary transitions (`5.0` & `30.0` -> `URGENT`, `30.01` & `60.0` -> `HIGH`, `60.01` & `90.0` -> `MODERATE`, `90.01` & `120.0` -> `LOW`).

---

## 4. Supporting Reports

- [frontend_workflow_results.csv](frontend_workflow_results.csv)
- [api_scenario_results.csv](api_scenario_results.csv)
- [prediction_result_validation.csv](prediction_result_validation.csv)
- [existing_drainx_regression_report.md](existing_drainx_regression_report.md)
- [docker_packaging_report.md](docker_packaging_report.md)
- [test_suite_summary.md](test_suite_summary.md)
- [phase_8_acceptance_decision.md](phase_8_acceptance_decision.md)
