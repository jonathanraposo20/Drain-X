# DRAIN-X Phase 9.2 — Full Frontend Browser E2E Report

**Date:** 2026-11-27  
**Browser:** Playwright Chromium (Headless, `1280x900`)  
**Servers:** FastAPI (`127.0.0.1:8000`) + Vite (`127.0.0.1:5173`) without Supabase credentials configured

---

## Summary

All **16** end-to-end browser workflows (grouped into 11 automated Playwright assertions in `frontend_e2e_results.csv`) **PASSED** with **0 uncaught page errors** (`page_errors = []`).

- Homepage and `/ml-predictor` loaded and survived full browser refresh (`page.reload()`) without Supabase credentials.
- All 3 training-derived rainfall presets (`Light Rain`, `Moderate Rain`, `Heavy Rain`) populated exact values and remained editable under `Manual Input`.
- Rapid double-click on submit triggered exactly `1` `POST /api/v1/ml/predict` network call (`network_calls=1`).
- Node 6 displayed the explicit `Advisory-Only Warning` banner.
- Session prediction history recorded 2 predictions and cleared to `0` via `Clear History`.
- Existing navigation (`SCADA TWIN`, `HISTORICAL PLAYBACK`, `GIS FLOOD INTELLIGENCE`, and return to `ML Model`) worked cleanly.
- Console note: 6 `503 Service Unavailable` messages were logged from background `/api/v1/simulation/state` polling on SCADA Twin (expected fail-closed behavior when `SUPABASE_AUTH_ENABLED=False` locally); zero ML console errors occurred.
