# Phase 11 — Test Results

**Date:** 2026-11-27

| Suite | Command | Passed | Failed | Blocked | Notes |
|---|---|---:|---:|---:|---|
| ML Pipeline | `ml\.venv\Scripts\python.exe -m pytest ml/tests -q` | 26 | 0 | 0 | All Phase 3–6 tests pass |
| Backend ML + Hydraulic/TTC + Contracts | `backend\.venv\Scripts\python.exe -m pytest tests/test_ml_prediction.py tests/test_hydraulic_and_prediction.py tests/test_contracts.py -q` | 20 | 0 | 0 | Zero 422 deprecation warnings |
| Frontend Full Vitest Suite (14 files) | `npm test -- --run` (in `frontend/`) | 113 | 0 | 0 | Includes `mlPredictor.test.tsx` (8) & `mlPredictionService.test.ts` (4) |
| Frontend TypeScript & Vite Build | `npx tsc --noEmit && npm run build` | PASS | 0 | 0 | Zero type or bundle errors |
| Playwright Browser E2E | `validate_phase9_e2e.py` | 11/11 groups | 0 | 0 | `page_errors=0` |
