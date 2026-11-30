# DRAIN-X Phase 8.1 — Application Startup & Live Endpoint Verification

**Timestamp (UTC):** 2026-11-27T03:25:51Z  
**Backend Server:** `uvicorn app.main:app --host 127.0.0.1 --port 8000` (`backend/.venv`)  
**Frontend Server:** `vite --host 127.0.0.1 --port 5173` (`frontend/`)

---

## 1. Backend Startup & Live Probes

- **Startup Status:** `Application startup complete. Uvicorn running on http://127.0.0.1:8000`
- **Model Loader:** Lazy singleton initialized on first `/api/v1/ml/*` request, loading frozen Phase 5.5 `classifier.joblib` (`rf_d8_l10`) and `regressor.joblib` (`hist_gb_log1p_target`) with zero Phase 4 fallback.
- **Warnings Observed:** `StarletteDeprecationWarning: 'HTTP_422_UNPROCESSABLE_ENTITY' is deprecated. Use 'HTTP_422_UNPROCESSABLE_CONTENT' instead.` (non-fatal).

| Endpoint | Method | Status | Observed Result |
|---|---|---|---|
| `/api/v1/health` | `GET` | `200 OK` | `{"status":"healthy","mode":"SIMULATION","operational_state":"MONITORING"}` |
| `/api/v1/status` | `GET` | `200 OK` | `{"system_name":"DRAIN-X","mode":"SIMULATION","operational_state":"MONITORING",...}` |
| `/api/v1/simulation/state` | `GET` | `503` | Expected fail-closed (`SUPABASE_AUTH_ENABLED=False`: `"Authentication is disabled; protected endpoint access denied."`) |
| `/api/v1/ml/metadata` | `GET` | `200 OK` | `model_version="1.1.0-phase5.5"`, `nodes=[2, 6, 9, 10, 11]`, `presets=['LIGHT_RAIN', 'MODERATE_RAIN', 'HEAVY_RAIN']` |
| `/api/v1/ml/predict` (Node 2, Moderate Rain) | `POST` | `200 OK` | `threshold_status="WARNING_ACTIVE"`, `ttf_minutes=52.41`, `risk_band="HIGH"`, `advisory_classifier_score=0.3486`, `node_reliability_status="NORMAL_EVALUATION"` |
| `/api/v1/ml/predict` (Node 6, Heavy Rain) | `POST` | `200 OK` | `threshold_status="BELOW_THRESHOLD"`, `ttf_minutes=null`, `risk_band="NO_VALID_WARNING"`, `advisory_classifier_score=0.1145`, `node_reliability_status="ADVISORY_ONLY"` |
| `/api/v1/ml/predict` (Node 999) | `POST` | `422` | `{"detail":"Unsupported node_id=999. Supported nodes: [2, 6, 9, 10, 11]."}` |

---

## 2. Frontend Startup & Live Vite Proxy Probes

- **Startup Status:** `VITE v6.4.5 ready in 550 ms` on `http://127.0.0.1:5173/`
- **Live Probes:**
  - `GET http://127.0.0.1:5173/`: `200 OK` (`has_root_div=True`)
  - `GET http://127.0.0.1:5173/ml-predictor`: `200 OK` (`has_root_div=True`)
  - `GET http://127.0.0.1:5173/api/v1/ml/metadata` (Vite `/api` proxy -> FastAPI): `200 OK` (`3688` bytes)
  - `GET http://127.0.0.1:5173/src/pages/MLPredictor.tsx`: `200 OK`
- **Errors:** Zero startup or module-serving errors. Both servers were cleanly terminated after verification.
