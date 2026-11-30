# Task A — Environment Readiness

**Verification Date:** 2026-11-27

- **Python Environments:** `backend/.venv` and `ml/.venv` (`Python 3.13.7`), with `fastapi==0.165.0`, `uvicorn==0.54.0`, `scikit-learn==1.9.1`, `joblib==1.6.0`, `numpy==2.5.5`, `pandas==3.1.1`.
- **Frontend Environment:** Node `v24.19.0`, npm `11.17.0`, Vite `6.4.5`, React `18.3.1`, TypeScript `5.9.3`, Recharts `2.15.4`.
- **Frozen Model Artifacts:** `ml/models/phase_5_5/selected/{classifier.joblib, regressor.joblib, inference_config.json}` verified present and SHA-256 unchanged.
- **Live Server Startup & Probes:**
  - `GET http://127.0.0.1:8000/api/v1/health`: **200 OK** (`mode="SIMULATION"`)
  - `GET http://127.0.0.1:8000/api/v1/ml/metadata`: **200 OK** (`model_version="1.1.0-phase5.5"`, `nodes=[2, 6, 9, 10, 11]`, `presets=['LIGHT_RAIN', 'MODERATE_RAIN', 'HEAVY_RAIN']`)
  - `GET http://127.0.0.1:5173/` and `/ml-predictor`: **200 OK**
