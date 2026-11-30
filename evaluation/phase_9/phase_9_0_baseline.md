# DRAIN-X Phase 9.0 — Baseline and Integrity Audit

**Date (UTC):** 2026-11-27  
**Git Branch:** `feature/ml-model`  
**Git Commit Hash:** `f62bc4386211e66d47e56663c7c10576ee7dae0d`

---

## 1. Git Working-Tree Baseline

- **Modified Tracked Files (4):**
  - `backend/app/api/v1/router.py`
  - `backend/requirements.txt`
  - `frontend/src/App.tsx`
  - `frontend/src/components/Header.tsx`
- **Untracked Directories/Files:** Phase 7 ML modules (`backend/app/api/v1/ml_prediction.py`, `backend/app/schemas/ml_prediction.py`, `backend/app/services/ml_*.py`, `backend/tests/test_ml_prediction.py`, `frontend/src/api/mlPredictionService.ts`, `frontend/src/components/ml/*`, `frontend/src/pages/MLPredictor.tsx`, `frontend/src/tests/mlPredictor.test.tsx`, `frontend/src/types/mlPrediction.ts`, `docs/ml_predictor/*`, `evaluation/phase_7/*`, `evaluation/phase_8/*`), plus `ml/`, `datasets/`, `evaluation/`.

## 2. Protected Artifact SHA-256 Baseline

| Artifact Key | SHA-256 | Matches Phase 6 |
|---|---|---|
| `p55_classifier` | `e41916c3f68a8bab9d18bebe417502dd35aabcab77463a050da5c32e963f0644` | `True` |
| `p55_regressor` | `ee090c55411526188c75307503f13abcba96a618c1ee14d12cb9ce2c6e992a8d` | `True` |
| `p55_inference_config` | `24f96377d80c12e92a80278ff1ab6847a0e4a24a38c7aa8d0a83674076e5c37b` | `True` |
| `p4_classifier` | `9e1efcf7c6779624b68f1df8f6c1b57c1b33ac1b0336ddcc3bfea8202b1a64c4` | `True` |
| `p4_regressor` | `609312e2062e9650baa2b82fbde14a52258d940f27d81ca524f7a8975e3c720d` | `True` |
| `test_classification_csv` | `b8022a7bc9d13248227b8fb621a89d931bd4721da133282331fe353bce4444c5` | `True` |
| `test_regression_csv` | `e45d48534c21a5e5ffd5cb6ee021e5940427f4686cbb1db2317e2bfd4ce545ca` | `True` |

## 3. Baseline Findings

1. `frontend/src/lib/supabase.ts` throws `Error('Missing Supabase environment variables')` at module import time when `VITE_SUPABASE_URL` or `VITE_SUPABASE_ANON_KEY` are unset, blocking `citizenAndMunicipal.test.tsx`, `gisDashboard.test.tsx`, `municipalOperationsDashboard.test.tsx`, and full-app browser startup.
2. `backend/Dockerfile` uses `backend/` as its build context without `.dockerignore` or `ml/models/phase_5_5/selected/` + `ml/src/refine_regressor.py`. `render.yaml` uses repo root and is unaffected.
3. Baseline test results (from Phase 8): ML `26 passed`; Backend ML+TTC+Contracts `20 passed`; Frontend `9 passed / 3 blocked` (`70 tests passed`).
