# DRAIN-X Phase 7 — Isolated Experimental ML API Integration Report

**Decision / Status:** **COMPLETED — ISOLATED EXPERIMENTAL INTEGRATION**  
**Frozen Model Version:** `1.1.0-phase5.5` (`rf_d8_l10` classifier @ `thr=0.30`, `k=1`, uncalibrated; `hist_gb_log1p_target` regressor clipped `[5.0, 120.0]` min)  
**Acceptance Category:** `CONDITIONAL EXPERIMENTAL INTEGRATION` (advisory demonstration only; not approved for operational flood warnings or autonomous control)

---

## 1. Repository Audit Summary

- **Backend:** Modular FastAPI monolith (`backend/app/main.py`) mounting `api_v1_router` at `/api/v1`. Existing physics-based TTC engine lives in `backend/app/services/prediction_engine.py`.
- **Frontend:** React 18 + TypeScript + Vite + Tailwind CSS (`frontend/src/App.tsx`, `Header.tsx`) using state-based `dashboardView` switching.
- **ML Artifacts:** Frozen Phase 5.5 artifacts in `ml/models/phase_5_5/selected/` (`classifier.joblib`, `regressor.joblib`, `inference_config.json`).
- **Key Integration Finding:** `regressor.joblib` uses `TransformedTargetRegressor(func=_ttf_log_fwd, inverse_func=_ttf_log_inv)` from `ml.src.refine_regressor`. Unpickling from `backend/` requires the repo root on `sys.path` and `pyyaml`, `scikit-learn==1.9.1`, `joblib`, `numpy`, and `pandas` in `backend/requirements.txt`.

---

## 2. Architecture & File Structure

### Files Created
- **Backend:**
  - `backend/app/services/ml_static_nodes.py`
  - `backend/app/services/ml_model_loader.py`
  - `backend/app/services/ml_feature_builder.py`
  - `backend/app/services/ml_prediction_service.py`
  - `backend/app/schemas/ml_prediction.py`
  - `backend/app/api/v1/ml_prediction.py`
  - `backend/tests/test_ml_prediction.py`
- **Frontend:**
  - `frontend/src/types/mlPrediction.ts`
  - `frontend/src/api/mlPredictionService.ts`
  - `frontend/src/components/ml/mlPresets.ts`
  - `frontend/src/components/ml/MLModelInformation.tsx`
  - `frontend/src/components/ml/MLScenarioSelector.tsx`
  - `frontend/src/components/ml/MLInputForm.tsx`
  - `frontend/src/components/ml/MLRiskIndicator.tsx`
  - `frontend/src/components/ml/MLPredictionResult.tsx`
  - `frontend/src/components/ml/MLPredictionHistory.tsx`
  - `frontend/src/pages/MLPredictor.tsx`
  - `frontend/src/tests/mlPredictor.test.tsx`
- **Documentation & Report:**
  - `docs/ml_predictor/architecture.md`
  - `docs/ml_predictor/api_documentation.md`
  - `docs/ml_predictor/model_limitations.md`
  - `docs/ml_predictor/input_feature_mapping.md`
  - `evaluation/phase_7/phase_7_integration_report.md`

### Files Modified
- `backend/app/api/v1/router.py` (registered `ml_prediction_router`)
- `backend/requirements.txt` (added `scikit-learn==1.9.1`, `joblib>=1.5.0`, `numpy>=2.0.0`, `pandas>=2.2.0`, `pyyaml>=6.0.0`)
- `frontend/src/components/Header.tsx` (added `ML Model` navigation button)
- `frontend/src/App.tsx` (added `ML_PREDICTOR` view + `/ml-predictor` URL path synchronization)

---

## 3. Raw Input Schema & 38-Feature Mapping

Uses **Approach C** (verified `Model_01` static node attributes + short causal SI time-series):
- `node_id` (`2, 6, 9, 10, 11`): Resolves 15 static infrastructure attributes.
- `rainfall_history_mm` (24 steps, 5-min increments = 120 min): Computes `rain_inc_mm`, `rain_intensity_mm_hr`, and `rain_cum_{15,30,60,120}m_mm`.
- `water_level_history_m` (7–24 steps, >= 30 min): Computes `water_level_m`, `freeboard_m`, `fill_ratio`, `wl_change_{5,15,30}m_m`, `wl_rate_15m_m_per_min`, and `wl_accel_15m_m_per_min2`.
- `outgoing_flow_history_lps` (7–24 steps) & `incoming_flow_history_lps` (required for Junction nodes `2, 11`; structurally `0.0` for Start nodes `6, 9, 10`): Computes all 9 flow/trend features.

Zero missing history is fabricated or zero-filled. Exact parity with `ml/processed/train/classification_dataset.csv` (`event_23`, Node `2`) is verified by automated test `test_4b_feature_values_match_training_csv_row`.

---

## 4. Training-Data Rainfall Presets

All presets are derived strictly from `ml/processed/train/classification_dataset.csv` (67 training events; never validation or locked Phase 6 test):
- **Light Rain (`event_35`, ~20th percentile):** 24 steps, 120-min total `27.686 mm`, peak `14.73 mm/hr`.
- **Moderate Rain (`event_23`, ~50th percentile):** 24 steps, 120-min total `44.958 mm`, peak `38.61 mm/hr`.
- **Heavy Rain (`event_59`, ~88th percentile):** 24 steps, 120-min total `76.708 mm`, peak `69.09 mm/hr`.

---

## 5. Verification & Protected Artifacts

- **ML Pipeline Regression (`ml/tests`):** `26 passed`.
- **Backend ML & Core Tests (`test_ml_prediction.py`, `test_hydraulic_and_prediction.py`, `test_contracts.py`):** `20 passed` (verified after final edit).
- **Frontend ML & Core Tests (`mlPredictor.test.tsx`, `client.test.ts`, `contracts.test.ts`, `streamClient.test.ts`):** `31 passed` (4 test files). *(Note: 3 pre-existing GIS/Municipal suites fail in local env without `VITE_SUPABASE_URL` / `VITE_SUPABASE_ANON_KEY`.)*
- **Frontend TypeScript & Vite Build (`tsc && vite build`):** Passed cleanly.
- **Protected Files:** `prediction_engine.py`, `ml/models/phase_5_5/selected/*`, `evaluation/phase_6/*`, firmware, and database schemas remain completely untouched.
