# Final Demonstration Acceptance Decision

**Decision:** **DEMO READY WITH LIMITATIONS**  
**Model Acceptance Category:** `CONDITIONAL EXPERIMENTAL INTEGRATION` (unchanged)

## Rationale
- Website loads cleanly at `http://127.0.0.1:5173/` and `/ml-predictor` without Supabase credentials.
- FastAPI backend (`/api/v1/health`, `/api/v1/ml/metadata`, `/api/v1/ml/predict`) is reachable and serves real Phase 5.5 inference.
- All 3 predefined scenarios (`Light`, `Moderate`, `Heavy Rain`), manual prediction, quick-fill, depth-above-invert helper, Recharts visualizations, session history, and error handling all passed live rehearsal with `0` uncaught page errors.
- All ML (`26`), backend (`20`), frontend (`113`), TypeScript, Vite build, and SHA-256 integrity checks (`7/7`) passed.

## Documented Limitations
1. **Experimental Scope:** Synthetic `UrbanFloodBench Model_01` only; not validated on real-world drainage networks or physical DRAIN-X hardware; Node 6 is `ADVISORY_ONLY`.
2. **Mobile (`390px`) Horizontal Overflow:** Minor horizontal scroll remains on narrow mobile viewports due to the multi-button header and 7-step input table; desktop/projector (`1280x900`) has zero overflow.
