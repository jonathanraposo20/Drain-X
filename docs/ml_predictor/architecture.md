# DRAIN-X Experimental ML Predictor — Architecture

## 1. Overview & Architectural Isolation

The Phase 7 ML Flood Time-to-Threshold (TTF) Predictor is an **isolated experimental module** integrated alongside the existing DRAIN-X system. It predicts the time until surcharge (`water_level_m >= surface_elevation_m`) within a **120-minute horizon** for individual 1D drainage manholes in the `UrbanFloodBench Model_01` synthetic network.

**Acceptance Category:** `CONDITIONAL EXPERIMENTAL INTEGRATION` (Phase 6)  
**Operational Status:** Advisory demonstration only — **not** approved for operational flood warnings or autonomous pump/gate actuation.

### Strict Isolation Guarantees
- Does **not** modify or call `backend/app/services/prediction_engine.py` (physics-based TTC engine).
- Does **not** feed ML predictions into `intervention_engine.py`, `state_store.py`, or any actuator/pump/gate directive.
- Does **not** modify ESP32 firmware, MQTT telemetry ingestion, blockage detection, or Supabase database schemas.
- Uses its own dedicated model loader, feature builder, prediction service, Pydantic schemas, FastAPI router (`/api/v1/ml/*`), frontend API service (`mlPredictionService.ts`), and UI view (`/ml-predictor`).

## 2. Backend Module Structure

- `backend/app/services/ml_static_nodes.py`: Verified SI static infrastructure attributes for supported `Model_01` nodes (`2`, `6`, `9`, `10`, `11`) and training-derived rainfall presets (`event_35`, `event_23`, `event_59`).
- `backend/app/services/ml_model_loader.py`: Thread-safe singleton loader for frozen Phase 5.5 artifacts (`classifier.joblib`, `regressor.joblib`, `inference_config.json`). Verifies 38-feature schema alignment, threshold (`0.30`), clipping bounds (`[5.0, 120.0]`), and node policy without retraining or falling back to Phase 4 models.
- `backend/app/services/ml_feature_builder.py`: Causal SI feature engineering matching `ml/src/feature_engineering.py` (38 exact features, no zero-filling of missing history, no future lookahead).
- `backend/app/services/ml_prediction_service.py`: Orchestrates input validation, feature construction, classifier thresholding (`0.30`, `k=1`), log-target regression (`[5, 120]` min clipping), already-surcharged handling, coarse risk-band mapping, and node reliability annotation.
- `backend/app/schemas/ml_prediction.py`: Strictly typed Pydantic v2 request/response contracts.
- `backend/app/api/v1/ml_prediction.py`: Dedicated FastAPI router mounted at `/api/v1/ml`.

## 3. Frontend Module Structure

- `frontend/src/types/mlPrediction.ts`: Synchronized TypeScript request/response interfaces.
- `frontend/src/api/mlPredictionService.ts`: Dedicated API client calling `/api/v1/ml/metadata` and `/api/v1/ml/predict` using the existing API base URL and auth token conventions.
- `frontend/src/pages/MLPredictor.tsx`: Standalone experimental page accessible via `/ml-predictor` and the `ML Model` header navigation item.
- `frontend/src/components/ml/*`:
  - `MLModelInformation.tsx`
  - `MLScenarioSelector.tsx`
  - `MLInputForm.tsx`
  - `MLRiskIndicator.tsx`
  - `MLPredictionResult.tsx`
  - `MLPredictionHistory.tsx` (session-level in-memory history; no database writes)
