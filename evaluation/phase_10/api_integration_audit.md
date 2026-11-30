# Phase 10.3 — API Integration Audit

## 1. Contract & Proxy Verification
- **Endpoints:** `GET /api/v1/ml/metadata` and `POST /api/v1/ml/predict`.
- **Base URL & Proxy:** `mlPredictionService.ts` uses `VITE_API_BASE_URL` or `/api/v1`, routed via `frontend/vite.config.ts` (`/api` -> `http://127.0.0.1:8000`).
- **Schema Parity:** `MLPredictRequest`, `MLPredictResponse`, and `MLMetadataResponse` in `frontend/src/types/mlPrediction.ts` match `backend/app/schemas/ml_prediction.py` field-for-field.
- **Loading & Duplicate Prevention:** `inFlightRef` + `isSubmitting` button disable prevent duplicate `POST /api/v1/ml/predict` calls.
- **Backend Unavailable:** Verified live by killing FastAPI mid-session; Vite proxy returned `503` JSON detail and `MLPredictionResult` displayed `PREDICTION FAILED` without fabricating a prediction.

## 2. Integration Gaps Identified
- **P2-01 (No Request Timeout):** `mlPredictionService.ts` (`mlRequest`) uses `fetch()` without an `AbortController` timeout.
- **P2-03 (Silent Metadata Fallback):** `MLPredictor.tsx` swallows `getMetadata()` errors (`.catch(() => {})`) with no user-visible notice when backend metadata cannot be loaded.
- **P3-01 (Deprecation Warning):** `backend/app/api/v1/ml_prediction.py` uses `status.HTTP_422_UNPROCESSABLE_ENTITY`, emitting a `StarletteDeprecationWarning`.
