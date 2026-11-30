# DRAIN-X Phase 7.1 — Final Implementation Audit

**Audit Date:** 2026-11-27  
**Scope:** Independent verification of Phase 7 Isolated Experimental ML Predictor integration (audit-only; zero application or artifact modifications).  
**Final Recommendation:** **ACCEPT WITH DOCUMENTED LIMITATIONS**

---

## 1. Executive Summary

The Phase 7 isolated ML predictor integration accurately reproduces the frozen Phase 5.5 inference pipeline (`rf_d8_l10` classifier @ `thr=0.30`, `k=1`, uncalibrated; `hist_gb_log1p_target` regressor clipped `[5.0, 120.0]` min) with **exact numerical parity** (`max_abs_diff = 0.000e+00`) against `ml/src/feature_engineering.py` across all 38 SI features. All 7 protected Phase 5.5 and Phase 6 SHA-256 hashes match identically, and the existing DRAIN-X TTC engine, firmware, and database schemas are untouched. Three pre-existing frontend GIS/Municipal test files remain **BLOCKED** in this local environment due to missing `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`, and container-only builds using `backend/Dockerfile` will need `ml/` mounted or copied into the image context.

---

## 2. Feature Parity Verification

Compared `ml/src/feature_engineering.py` (`build_node_event_features`) against `backend/app/services/ml_feature_builder.py` (`build_inference_features`) on actual `UrbanFloodBench Model_01` training events (`event_23` Node 2, `event_35` Node 6, `event_59` Node 11 at `t_idx=30`):

- **Number of features compared:** `38`
- **Exact feature-name & order match:** `True` (`list(inf_df.columns) == FEATURE_COLUMNS`)
- **Maximum absolute numerical difference:** `0.000e+00`
- **Features with differences:** None (`[]`)
- **Parity status:** **PASS**

Causal integrity verified:
- All lags (`5m` = 1 step, `15m` = 3 steps, `30m` = 6 steps) and rolling rainfall sums (`15m` = 3, `30m` = 6, `60m` = 12, `120m` = 24 steps) are strictly causal (no future lookahead).
- Missing history (`<24` rainfall steps, `<7` water-level/flow steps, or missing `incoming_flow_history_lps` on Junction nodes `2, 11`) raises `MLFeatureEngineeringError` (HTTP `422`) with zero fabrication or silent zero-filling.

---

## 3. Raw Input Schema

Backend schema: `MLPredictRequest` (`backend/app/schemas/ml_prediction.py`) synchronized with `MLPredictRequest` (`frontend/src/types/mlPrediction.ts`).

| Field Name | Type | Unit | Required | Validation / Bounds | History Length | Dependent Engineered Features |
|---|---|---|---|---|---|---|
| `node_id` | `int` | ID | Yes | Must be in `{2, 6, 9, 10, 11}` | — | All 15 static infrastructure features |
| `scenario_label` | `str` | — | No (default `"Manual Input"`) | `max_length=80` | — | Response/history metadata only |
| `reference_timestamp_utc` | `datetime \| null` | ISO 8601 UTC | No | Valid UTC datetime | — | Response `generated_at_utc` |
| `timestep_minutes` | `float` | `min` | No (default `5.0`) | Must equal `5.0` | — | Lag/intensity scaling |
| `rainfall_history_mm` | `List[float]` | `mm` (5-min inc) | Yes | Finite, `[0.0, 500.0]` | Exactly `24` (120 min) | `rain_inc_mm`, `rain_intensity_mm_hr`, `rain_cum_{15,30,60,120}m_mm` |
| `water_level_history_m` | `List[float]` | `m` | Yes | Finite, `[invert - 1.0, surface + 10.0]` | `7` to `24` (>=30 min) | `water_level_m`, `freeboard_m`, `fill_ratio`, `wl_change_{5,15,30}m_m`, `wl_rate_15m_m_per_min`, `wl_accel_15m_m_per_min2` |
| `outgoing_flow_history_lps` | `List[float]` | `L/s` | Yes | Finite, same length as `water_level_history_m` | `7` to `24` (>=30 min) | `outgoing_flow_lps`, `net_inflow_lps`, `outgoing_flow_change_{15,30}m_lps`, `outgoing_flow_trend_{15,30}m_lps_per_min` |
| `incoming_flow_history_lps` | `List[float] \| null` | `L/s` | Required for Junction (`2, 11`); Optional/`0.0` for Start (`6, 9, 10`) | Finite, same length as `water_level_history_m`; must be `0.0` or `null` for Start nodes | `7` to `24` (>=30 min) | `incoming_flow_lps`, `net_inflow_lps`, `incoming_flow_change_{15,30}m_lps` |

---

## 4. Static Node Verification

Verified `backend/app/services/ml_static_nodes.py` against `ml.src.data_loader.load_static_network()` + `ml.src.feature_engineering._extract_static_node_features()` for all 5 supported nodes (`2, 6, 9, 10, 11`):

- **Maximum static attribute difference across all 15 static features x 5 nodes:** `0.000e+00` (`mismatches=[]`).
- **Start Node Incoming-Flow Structural Check:**
  - Node `2` (Junction): `incoming_edges=[14]`, `is_start_node=0.0`, `in_pipe_count=1.0` -> `incoming_flow_history_lps` **required**.
  - Node `6` (Start, Advisory-Only): `incoming_edges=[]`, `is_start_node=1.0`, `in_pipe_count=0.0` -> structurally `0.0` incoming flow (`ml/src/feature_engineering.py` line 149).
  - Node `9` (Start): `incoming_edges=[]`, `is_start_node=1.0`, `in_pipe_count=0.0` -> structurally `0.0` incoming flow.
  - Node `10` (Start): `incoming_edges=[]`, `is_start_node=1.0`, `in_pipe_count=0.0` -> structurally `0.0` incoming flow.
  - Node `11` (Junction): `incoming_edges=[15]`, `is_start_node=0.0`, `in_pipe_count=1.0` -> `incoming_flow_history_lps` **required**.

---

## 5. Rainfall Preset Evidence

Verified against `ml/processed/train/classification_dataset.csv` (67 training events), `validation/classification_dataset.csv`, and `test/classification_dataset.csv`:

| Preset | Event ID | Partition Check | Peak Window Index | Duration | 120-min Total (mm) | Peak 5-min Inc (mm) | Peak Intensity (mm/hr) | Training Quantile |
|---|---|---|---|---|---|---|---|---|
| Light Rain | `event_35` | `train=True, val=False, test=False` | `276` (`253..276`) | 120 min (24 steps) | `27.6860` | `1.2277` | `14.73` | `0.209` (~21st pct) |
| Moderate Rain | `event_23` | `train=True, val=False, test=False` | `54` (`31..54`) | 120 min (24 steps) | `44.9580` | `3.2173` | `38.61` | `0.507` (~51st pct) |
| Heavy Rain | `event_59` | `train=True, val=False, test=False` | `63` (`40..63`) | 120 min (24 steps) | `76.7080` | `5.7573` | `69.09` | `0.881` (~88th pct) |

All presets are editable in `MLInputForm.tsx` and are never locked or silently altered by the frontend.

---

## 6. Model Loading and Inference Verification

- **Singleton & Integrity:** `Phase55ModelLoader` loads `classifier.joblib`, `regressor.joblib`, and `inference_config.json` once, verifies `38` features, `rf_d8_l10`, `hist_gb_log1p_target`, `thr=0.30`, `k=1`, `[5.0, 120.0]` clipping, and node policy (`[2, 9, 10, 11]` normal, `[6]` advisory-only). No Phase 4 fallback exists; `calibrator.joblib` is not loaded or exposed.
- **Observed Route Responses (`predict_ml_flood_ttf`):**
  - **Normal Node (Node 2, Moderate Rain fixture):** `threshold_status="WARNING_ACTIVE"`, `warning_triggered=true`, `ttf_minutes=52.41`, `risk_band="HIGH"`, `advisory_classifier_score=0.3486`, `node_reliability_status="NORMAL_EVALUATION"`.
  - **Advisory-Only Node (Node 6, Heavy Rain fixture):** `threshold_status="BELOW_THRESHOLD"`, `warning_triggered=false`, `ttf_minutes=null`, `risk_band="NO_VALID_WARNING"`, `advisory_classifier_score=0.1145`, `node_reliability_status="ADVISORY_ONLY"`.
  - **Already Surcharged (Node 2, `water_level_m = surface + 0.02`):** `threshold_status="ALREADY_SURCHARGED"`, `warning_triggered=true`, `ttf_minutes=null`, `risk_band="ALREADY_SURCHARGED"`, `advisory_classifier_score=0.3648`.
  - **Invalid Input / Insufficient History / Unsupported Node:** Raises `HTTPException(422)`.
  - **Missing Model Artifact:** Raises `HTTPException(503)` with generic detail (`"Experimental ML model artifacts are currently unavailable."`), leaking no filesystem paths or stack traces.

---

## 7. API & Frontend Contract Verification

- `GET /api/v1/ml/metadata` and `POST /api/v1/ml/predict` match `MLMetadataResponse`, `MLPredictRequest`, and `MLPredictResponse` in `frontend/src/types/mlPrediction.ts`.
- `MLPredictor.tsx` enforces `inFlightRef` + `disabled={isSubmitting}` to prevent duplicate submissions, shows loading status, renders API errors without fabricating results, maintains session-only history with Clear History, displays the Node 6 advisory-only warning, and prominently displays the experimental disclaimer.
- Confirmed zero references from ML modules to `prediction_engine.py`, `intervention_engine.py`, pump/gate directives, or actuator controls.

---

## 8. Test Results

| Suite | Command | Passed | Failed | Skipped | Blocked |
|---|---|---|---|---|---|
| ML Pipeline | `ml/.venv/Scripts/python.exe -m pytest ml/tests -q` | 26 | 0 | 0 | 0 |
| Backend ML + Core TTC/Contracts | `backend/.venv/Scripts/python.exe -m pytest tests/test_ml_prediction.py tests/test_hydraulic_and_prediction.py tests/test_contracts.py -v` | 20 | 0 | 0 | 0 |
| Frontend Runnable Suites (9 files) | `npm test -- --run` (in `frontend/`) | 70 | 0 | 0 | 0 |
| Frontend Supabase-Dependent Suites (3 files) | `citizenAndMunicipal.test.tsx`, `gisDashboard.test.tsx`, `municipalOperationsDashboard.test.tsx` | 0 | 0 | 0 | 3 (`BLOCKED`: missing `VITE_SUPABASE_URL` & `VITE_SUPABASE_ANON_KEY`) |
| Frontend Typecheck & Build | `npx tsc --noEmit && npm run build` | PASS | 0 | 0 | 0 |

---

## 9. Git Integrity

- **Modified tracked files (`git diff --name-only`, 4 files):**
  - `backend/app/api/v1/router.py` (+2 lines)
  - `backend/requirements.txt` (+5 lines)
  - `frontend/src/App.tsx` (+33 / -3 lines)
  - `frontend/src/components/Header.tsx` (+24 / -3 lines)
- **Protected Artifacts (`evaluation/phase_6/artifact_hashes_before_after.csv`):** All 7 SHA-256 hashes (`p55_classifier`, `p55_regressor`, `p55_inference_config`, `p4_classifier`, `p4_regressor`, `test_classification_csv`, `test_regression_csv`) matched `True`.
- **Untouched:** `backend/app/services/prediction_engine.py`, `firmware/`, `database/`, `evaluation/phase_6/`, and `ml/models/phase_5_5/selected/`.

---

## 10. Defects and Limitations

1. **Docker Build Context (`backend/Dockerfile`):** `backend/Dockerfile` copies only `backend/` (`COPY . /app/`), whereas `Phase55ModelLoader` loads `../ml/models/phase_5_5/selected/` and unpickling `regressor.joblib` imports `ml.src.refine_regressor`. *Proposed fix (for future deployment phase):* Build from repo root or copy `ml/models/phase_5_5/selected/` and `ml/src/refine_regressor.py` into the backend container image.
2. **Pre-existing Frontend Test Env Vars:** `frontend/src/lib/supabase.ts` throws at import time when `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` are unset, blocking 3 pre-existing GIS/Municipal test files in local offline runs.
3. **Direct Route Testing in `test_15_and_16`:** `test_15_and_16` invokes `get_ml_metadata` and `predict_ml_flood_ttf` directly rather than via `starlette.testclient.TestClient(app)`, which hung on Windows with `httpx 0.29.0` + `lifespan` background loops.

---

## 11. Final Recommendation

**ACCEPT WITH DOCUMENTED LIMITATIONS**
