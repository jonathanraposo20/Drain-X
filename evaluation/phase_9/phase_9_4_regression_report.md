# DRAIN-X Phase 9.4 — Full Regression Test Report

**Date:** 2026-11-27

| Suite / Check | Command | Passed | Failed | Skipped | Blocked | Notes |
|---|---|---|---|---|---|---|
| ML Pipeline Tests | `ml\.venv\Scripts\python.exe -m pytest ml/tests -q` | 26 | 0 | 0 | 0 | All Phase 3–6 tests pass |
| Backend ML + Hydraulic/TTC + Contracts | `backend\.venv\Scripts\python.exe -m pytest tests/test_ml_prediction.py tests/test_hydraulic_and_prediction.py tests/test_contracts.py -q` | 20 | 0 | 0 | 0 | 8 ML + 5 hydraulic/TTC + 7 contracts |
| Frontend Full Vitest Suite (13 files) | `npm test -- --run` (in `frontend/`) | 108 | 0 | 0 | 0 | All 13 files pass, including 3 previously blocked suites & `supabaseHardening.test.tsx` |
| Frontend TypeScript Typecheck | `npx tsc --noEmit` | PASS | 0 | 0 | 0 | Zero errors |
| Frontend Production Build | `npm run build` (`tsc && vite build`) | PASS | 0 | 0 | 0 | Cleanly built `dist/` |
| Playwright Browser E2E | `validate_phase9_e2e.py` | 11/11 groups (16 workflows) | 0 | 0 | 0 | `page_errors=0` |
| Docker Container Build/Run | `where.exe docker` | 0 | 0 | 0 | 1 | `docker` CLI unavailable locally; minimal COPY layout verified (`DOCKER_LAYOUT_OK: 1.1.0-phase5.5 rc=0`) |
