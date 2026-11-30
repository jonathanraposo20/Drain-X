# DRAIN-X Phase 8.8 — Docker Packaging Audit

**Audit Date:** 2026-11-27  
**Docker CLI Availability:** Not installed in this Windows environment (`where.exe docker` returned no executable). Container build/run is therefore **BLOCKED** locally; findings below are based on static inspection of `backend/Dockerfile`, `render.yaml`, and `backend/app/services/ml_model_loader.py`.

---

## 1. Current Packaging Gap

- `backend/Dockerfile` currently uses `backend/` as its build context (`COPY requirements.txt .` and `COPY --chown=drainx:drainx . /app/`).
- However, `Phase55ModelLoader` resolves `repo_root = Path(__file__).resolve().parents[3]` and loads:
  1. `ml/models/phase_5_5/selected/inference_config.json`
  2. `ml/models/phase_5_5/selected/classifier.joblib`
  3. `ml/models/phase_5_5/selected/regressor.joblib`
- Unpickling `regressor.joblib` imports `ml.src.refine_regressor` (`_ttf_log_fwd`, `_ttf_log_inv`).
- In a container built solely from `backend/`, `ml/` is absent, causing `/api/v1/ml/*` to return `503 Service Unavailable`.
- Meanwhile, `render.yaml` clones the full repository and runs `pip install -r backend/requirements.txt` + `cd backend && uvicorn app.main:app ...`, so Render **does** have `ml/` available on disk.

## 2. Recommended Minimum Safe Packaging Solution (For Future Deployment Phase)

1. **Build Context:** Set Docker build context to the **repository root** (`c:\Drain-X`), not `backend/`.
2. **Required `COPY` Instructions:**
   - `COPY backend/requirements.txt /app/backend/requirements.txt`
   - `COPY backend/app /app/backend/app`
   - `COPY ml/__init__.py /app/ml/__init__.py`
   - `COPY ml/src/__init__.py /app/ml/src/__init__.py`
   - `COPY ml/src/refine_regressor.py /app/ml/src/refine_regressor.py`
   - `COPY ml/src/model_comparison.py /app/ml/src/model_comparison.py`
   - `COPY ml/models/phase_5_5/selected/classifier.joblib /app/ml/models/phase_5_5/selected/classifier.joblib`
   - `COPY ml/models/phase_5_5/selected/regressor.joblib /app/ml/models/phase_5_5/selected/regressor.joblib`
   - `COPY ml/models/phase_5_5/selected/inference_config.json /app/ml/models/phase_5_5/selected/inference_config.json`
3. **Excluded Resources (`.dockerignore`):**
   - Exclude `datasets/`, `ml/processed/`, `ml/models/candidate/`, `ml/models/phase_5_5/candidates/`, `.venv/`, `backend/.venv/`, `frontend/`, and `.env*` secrets.
4. **Working Directory & Command:**
   - `WORKDIR /app/backend`
   - `CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000} --workers 1"]`
