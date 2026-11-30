# Task H — College Demonstration Script (5–7 Minutes)

1. **Introduce DRAIN-X (30s):** Open `http://127.0.0.1:5173/` and show the SCADA Twin dashboard (physics-based TTC engine). Explain that the ML Predictor is a separate, isolated experimental module.
2. **Open ML Predictor (30s):** Click **ML Model** in the top bar (`/ml-predictor`). Point out the model metadata (`1.1.0-phase5.5`, 120-min horizon, `UrbanFloodBench Model_01`) and the **Experimental Disclaimer** banner.
3. **Predefined Scenarios (2 min):**
   - Click **Light Rain** (`event_35`), **Moderate Rain** (`event_23`), and **Heavy Rain** (`event_59`) on **Node 2**.
   - Point out how each preset loads real training-derived rainfall (24 steps) and hydraulic profiles (7 steps), reflected live in the **Rainfall Bar Chart** and **Water-Level Line Chart** (with red `Surface` surcharge threshold).
   - Click **Run Experimental ML Prediction** to show real FastAPI inference (`NO VALID WARNING` for steady/draining states).
4. **Manual Input & Helpers (2 min):**
   - Click **Manual Input** and select **Node 9** (Start node—note how `Incoming Flow` hides automatically because Start nodes have 0 incoming pipes).
   - Use **Quick-Fill Intensity** (e.g., `24 mm/hr` -> `2.0 mm / 5 min`) and **Depth Above Invert** (e.g., `0.50 m` -> `91.39 m`), or set `Water Level t (Now)` to `91.35 m` and click **Run Experimental ML Prediction** to show a `HIGH (~37.5 min)` advisory estimate and uncalibrated score (`0.3225` vs. `0.30` threshold).
5. **History & Safety Boundaries (1 min):**
   - Show **Session Prediction History** (and **Clear History**).
   - Select **Node 6** to highlight the **Advisory-Only Warning** and reiterate that this synthetic-trained model is advisory only and never triggers physical pumps or gates.
