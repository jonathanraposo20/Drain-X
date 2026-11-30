# DRAIN-X Phase 9 — Final Report

**Date:** 2026-11-27  
**Branch:** `feature/ml-model`  
**Acceptance Status:** **ACCEPT WITH LIMITATIONS** (`CONDITIONAL EXPERIMENTAL INTEGRATION` preserved)

---

## 1. Changes Implemented

- **Supabase Environment Hardening (Phase 9.1):**
  - `frontend/src/lib/supabase.ts`: Replaced module-import throw with nullable `supabase`, `isSupabaseConfigured`, `SUPABASE_CONFIG_ERROR_MESSAGE`, and `getSupabaseClient()`.
  - `frontend/src/auth/AuthContext.tsx`: Added `isConfigured` / `configError`; fail-closed `signIn`/`signOut` when unconfigured (no fake sessions).
  - `frontend/src/auth/LoginPanel.tsx`: Displays explicit configuration-unavailable alert banner when `!isConfigured`.
  - `frontend/src/tests/supabaseHardening.test.tsx`: Added 5 tests covering missing config, fail-closed auth, `LoginPanel` alert, `App`/`MLPredictor` navigation without Supabase, and valid env var initialization.
- **Docker Packaging Correction (Phase 9.3):**
  - `backend/Dockerfile`: Updated build context to repository root and added targeted `COPY` instructions for `ml/src/__init__.py`, `ml/src/refine_regressor.py`, `ml/src/model_comparison.py`, and frozen `ml/models/phase_5_5/selected/` artifacts.
  - `.dockerignore`: Created at repository root to exclude raw/processed datasets, candidate models, calibrator, virtualenvs, frontend, docs, evaluation, and `.env*` secrets.

## 2. Verification Summary

- **Browser E2E (Phase 9.2):** All 16 workflows (11 Playwright groups) passed with `page_errors=0` without Supabase credentials configured.
- **Regression Suite (Phase 9.4):**
  - `ml/tests`: `26 passed`
  - `backend` (`test_ml_prediction.py`, `test_hydraulic_and_prediction.py`, `test_contracts.py`): `20 passed`
  - `frontend` (all 13 Vitest files): `108 passed`
  - `tsc --noEmit` & `vite build`: `PASS`
- **Model & Artifact Integrity (Phase 9.5):** All 7 protected SHA-256 hashes matched `True`; 38-feature schema, `rf_d8_l10` (`thr=0.30`, `k=1`), `hist_gb_log1p_target` (`[5, 120]` min), Node 6 `ADVISORY_ONLY`, `prediction_engine.py`, firmware, and database schemas remain untouched.
- **Docker Validation:** Simulated minimal COPY layout loaded `1.1.0-phase5.5` cleanly (`rc=0`); live `docker build`/`docker run` could not run because `docker` CLI is not installed in this environment.

## 3. Remaining Limitations & Recommendations

1. **Docker Engine Unavailable Locally:** Run `docker build -f backend/Dockerfile -t drainx-backend .` and smoke-test `/api/v1/health`, `/api/v1/ml/metadata`, and `/api/v1/ml/predict` in a Docker-enabled CI/host environment before container deployment.
2. **Experimental Model Status:** The ML predictor remains `CONDITIONAL EXPERIMENTAL INTEGRATION` (synthetic `UrbanFloodBench Model_01` only; advisory-only; Node 6 restricted).
