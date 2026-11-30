# DRAIN-X Phase 8.7 — Existing DRAIN-X Regression Report

**Audit Date:** 2026-11-27

## 1. Isolation Verification

- **Physics TTC Engine (`backend/app/services/prediction_engine.py`):** Unmodified (`git diff` shows 0 changes).
- **Actuator / Pump / Screening Logic:** Zero imports or calls from `ml_prediction*` modules to `intervention_engine.py`, `screening_mechanism.py`, `state_store.py`, or `persistence_repository.py`.
- **ESP32 Firmware & Database Schemas:** Unmodified (`firmware/` and `database/` have 0 changes).
- **Existing API Endpoints:** Live probes confirmed `/api/v1/health` (`200 OK`) and `/api/v1/status` (`200 OK`) operate identically; `/api/v1/simulation/state` returns `503` when `SUPABASE_AUTH_ENABLED=False` (unchanged fail-closed security behavior).

## 2. Regression Test Evidence

- `test_hydraulic_and_prediction.py`: All 5 hydraulic, blockage, TTC, and fault-detector tests pass.
- `test_contracts.py`: All 7 data contract tests pass.
- `test_ml_prediction.py::test_17_existing_ttc_prediction_engine_untouched`: Passes.
- Frontend existing suites (`client.test.ts`, `contracts.test.ts`, `streamClient.test.ts`, `playbackEngine.test.ts`, `diversionGateTwin.test.tsx`, `longitudinalSideDrainTwin.test.tsx`, `historicalPlayback.test.tsx`, `streamIntegration.test.tsx`): All 63 existing tests in those 8 suites pass.
