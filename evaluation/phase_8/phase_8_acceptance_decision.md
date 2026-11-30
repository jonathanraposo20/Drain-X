# DRAIN-X Phase 8 — Acceptance Decision

**Decision:** **ACCEPT WITH LIMITATIONS**  
**Model Acceptance Category:** `CONDITIONAL EXPERIMENTAL INTEGRATION` (unchanged)

---

## Rationale & Evidence

1. **Core ML Integration Verified:**
   - Live FastAPI endpoints (`/api/v1/ml/metadata`, `/api/v1/ml/predict`), frozen Phase 5.5 models (`rf_d8_l10` @ `0.30`, `k=1`; `hist_gb_log1p_target` clipped `[5, 120]` min), coarse risk-band boundaries (`P01`–`P18`), and 16 live API scenarios (`S01`–`S16`) all passed.
   - Isolated frontend ML Predictor tests (`mlPredictor.test.tsx`, 7/7), TypeScript typecheck (`tsc --noEmit`), and Vite production build (`npm run build`) all passed.
   - Complete isolation from `prediction_engine.py`, actuator logic, ESP32 firmware, database schemas, and Phase 5.5/6 artifacts confirmed.

2. **Documented Limitations (Why Not Unconditional `ACCEPT`):**
   - **Browser E2E Blocked Without Supabase Env Vars:** In `frontend/src/lib/supabase.ts`, missing `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` throws at module import time when `App.tsx -> AuthContext.tsx` loads in a real browser, blocking live Playwright E2E navigation on `App.tsx` and blocking 3 pre-existing GIS/Municipal Vitest suites. *(Proposed future fix: lazy-initialize or guard `supabase.ts` when auth/GIS is not configured, or provide `.env` test credentials.)*
   - **Docker Container Build Context:** `docker` CLI is unavailable in this environment, and `backend/Dockerfile` copies only `backend/` rather than the required `ml/models/phase_5_5/selected/` and `ml/src/refine_regressor.py` artifacts.
   - **Experimental Scope:** Model remains `CONDITIONAL EXPERIMENTAL INTEGRATION` (synthetic `UrbanFloodBench Model_01` only; advisory-only; Node 6 restricted).
