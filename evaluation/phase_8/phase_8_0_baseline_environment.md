# DRAIN-X Phase 8.0 — Baseline Environment Check

**Timestamp (UTC):** 2026-11-27T03:16:30Z  
**Git Commit Hash:** `f62bc4386211e66d47e56663c7c10576ee7dae0d`  
**Acceptance Status:** `CONDITIONAL EXPERIMENTAL INTEGRATION` (unchanged)

---

## 1. Runtime & Dependency Environment

- **Python:** `3.13.7` (`backend\.venv\Scripts\python.exe` and `ml\.venv\Scripts\python.exe`)
- **Backend Dependencies:** `fastapi==0.165.0`, `uvicorn==0.54.0`, `pydantic==2.14.4`, `pydantic-settings==2.16.3`, `scikit-learn==1.9.1`, `joblib==1.6.0`, `numpy==2.5.5`, `pandas==3.1.1`, `pyyaml==6.0.4`, `pytest==9.2.0`
- **Node.js / npm:** `v24.19.0` / `11.17.0`
- **Frontend Dependencies:** Installed in `frontend/node_modules` (`react@18.3.1`, `vite@6.4.5`, `typescript@5.9.3`, `vitest@3.2.7`, `lucide-react@0.475.0`, `tailwindcss@3.4.19`)

## 2. Configuration & Ports

- **Backend Port:** `8000` (`uvicorn app.main:app --host 0.0.0.0 --port 8000`)
- **Frontend Port:** `5173` (`vite`, proxying `/api` to `http://127.0.0.1:8000`)
- **Frontend API Base URL:** Defaults to `/api/v1` (or `VITE_API_BASE_URL` + `/api/v1` when set)
- **Environment Files:** `backend/.env`, `frontend/.env`, `frontend/.env.local` are not present (`False`); backend runs in `SIMULATION` mode with in-memory fallback (`SUPABASE_AUTH_ENABLED=False`). Frontend `src/lib/supabase.ts` requires `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` for Supabase-backed GIS/Municipal views.

## 3. Model Artifact Availability

- `ml/models/phase_5_5/selected/classifier.joblib`: Present (`True`)
- `ml/models/phase_5_5/selected/regressor.joblib`: Present (`True`)
- `ml/models/phase_5_5/selected/inference_config.json`: Present (`True`)

## 4. Git Working-Tree & Protected Resources

- **Modified Tracked Files (4):**
  - `backend/app/api/v1/router.py`
  - `backend/requirements.txt`
  - `frontend/src/App.tsx`
  - `frontend/src/components/Header.tsx`
- **Protected Resources Verified Untouched:**
  - `backend/app/services/prediction_engine.py` (existing TTC engine)
  - `firmware/` (ESP32 firmware)
  - `database/` (SQL schemas)
  - `ml/models/phase_5_5/selected/*` (frozen Phase 5.5 artifacts)
  - `evaluation/phase_6/*` (locked Phase 6 reports and test data)
