# Phase 10.7 — Test Coverage Audit

## 1. Existing Coverage
- **Backend (`backend/tests/test_ml_prediction.py`):** 8 test functions covering singleton loading, 38-feature schema/order, training CSV parity (`event_23` Node 2), missing/invalid history rejection, threshold `0.30`, `k=1`, `[5, 120]` clipping, Node 6 advisory-only, unsupported node `422`, and missing artifact `503`.
- **Frontend (`frontend/src/tests/mlPredictor.test.tsx`):** 7 tests covering `Header` navigation, disclaimer, negative rainfall validation, preset loading/editing, loading/duplicate prevention/history/clear history, API error rendering, and Node 6 warning.
- **Browser E2E (`validate_phase9_e2e.py` / `audit_phase10_workflows.py`):** 16+ workflows verified live in Playwright Chromium.

## 2. Missing Test Coverage
1. **Unit tests for `frontend/src/api/mlPredictionService.ts`** (`mlPredictionService.test.ts` — `validateMLPredictRequest` edge cases: wrong rainfall length, wrong wl/flow length, junction missing `incoming_flow_history_lps`, non-zero start node incoming flow, `ApiError` parsing, and request timeout).
2. **Backend direct `TestClient` / ASGI HTTP test** for `POST /api/v1/ml/predict` with `503` and `422` status codes (currently `test_15_and_16` calls route functions directly).
3. **Frontend test for `GET /api/v1/ml/metadata` failure banner** and **already-surcharged UI rendering**.
