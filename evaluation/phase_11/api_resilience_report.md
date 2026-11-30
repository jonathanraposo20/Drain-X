# Phase 11 — API Resilience Report (`Milestone 11.3`)

1. **15-Second Request Timeout (`frontend/src/api/mlPredictionService.ts`):**
   - `mlRequest()` creates an `AbortController` with `ML_REQUEST_TIMEOUT_MS = 15000`, clears the timer in `finally`, and maps `AbortError` to `ApiError(408, "Request timed out after 15 seconds while waiting for the ML backend.")`.
   - Duplicate-submission protection (`inFlightRef` + `disabled={isSubmitting}`) and HTTP `422`/`503` detail parsing are preserved.
2. **Metadata Failure Warning (`frontend/src/pages/MLPredictor.tsx` & `MLModelInformation.tsx`):**
   - When `GET /api/v1/ml/metadata` fails, `MLPredictor` displays a non-blocking amber status banner (`Unable to reach /api/v1/ml/metadata; displaying cached Phase 5.5 configuration and training-derived presets.`).
   - `MLModelInformation.tsx` displays `'Unavailable (metadata offline)'` instead of inventing a live version string when `metadata` is `null`.
3. **Validation Error Clearing (`frontend/src/pages/MLPredictor.tsx`):**
   - Editing any rainfall, water-level, outgoing-flow, or incoming-flow field immediately clears stale `validationError` messages while preserving full validation on submit.
4. **Deprecated Status Code Cleanup (`backend/app/api/v1/ml_prediction.py`):**
   - Replaced `status.HTTP_422_UNPROCESSABLE_ENTITY` with `status.HTTP_422_UNPROCESSABLE_CONTENT`, eliminating the Starlette deprecation warning.
