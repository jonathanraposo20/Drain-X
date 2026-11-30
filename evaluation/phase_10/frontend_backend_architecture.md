# Phase 10.0 — Frontend & Backend Dependency Architecture

## 1. Frontend Entry & Navigation
- **Entry Point:** `frontend/src/main.tsx` -> `AuthProvider` (`frontend/src/auth/AuthContext.tsx`) -> `App` (`frontend/src/App.tsx`).
- **Navigation:** `frontend/src/components/Header.tsx` renders 5 view-switcher buttons (`SCADA TWIN`, `HISTORICAL PLAYBACK`, `GIS FLOOD INTELLIGENCE`, `MUNICIPAL QUEUE`, `ML Model`). `App.tsx` synchronizes `dashboardView === 'ML_PREDICTOR'` with `/ml-predictor` via `window.history.pushState` and `popstate`.

## 2. ML Predictor Module Map
- **Page:** `frontend/src/pages/MLPredictor.tsx`
- **Child Components (`frontend/src/components/ml/`):**
  - `MLModelInformation.tsx` (metadata & experimental disclaimer)
  - `MLScenarioSelector.tsx` (Manual / Light / Moderate / Heavy Rain)
  - `MLInputForm.tsx` (node selector, 24-step rainfall, 7-step water level & flow)
  - `MLPredictionResult.tsx` & `MLRiskIndicator.tsx` (coarse TTF, risk band, uncalibrated score, Node 6 warning, limitations)
  - `MLPredictionHistory.tsx` (session-only in-memory table + Clear History)
  - `mlPresets.ts` (fallback node metadata & training-derived rainfall presets)
- **API Client & Types:** `frontend/src/api/mlPredictionService.ts` -> `frontend/src/types/mlPrediction.ts` -> Vite proxy `/api` (`frontend/vite.config.ts`) -> FastAPI `http://127.0.0.1:8000/api/v1/ml/*`.

## 3. Backend ML Module Map
- **Router Registration:** `backend/app/main.py` -> `api_v1_router` (`backend/app/api/v1/router.py`) -> `ml_prediction.router` (`backend/app/api/v1/ml_prediction.py`).
- **Schemas:** `backend/app/schemas/ml_prediction.py` (`MLPredictRequest`, `MLPredictResponse`, `MLMetadataResponse`).
- **Inference Pipeline:**
  1. `ml_prediction_service.py` (`MLPredictionService`)
  2. `ml_model_loader.py` (`Phase55ModelLoader` singleton -> `ml/models/phase_5_5/selected/{classifier.joblib, regressor.joblib, inference_config.json}` + `ml/src/refine_regressor.py`)
  3. `ml_feature_builder.py` (`build_inference_features` -> exact 38-column SI DataFrame)
  4. `ml_static_nodes.py` (`STATIC_NODE_ATTRIBUTES`, `RAINFALL_PRESETS`)
- **Isolation Confirmed:** Zero imports or calls to `prediction_engine.py`, `intervention_engine.py`, `state_store.py`, `firmware/`, or `database/`.
