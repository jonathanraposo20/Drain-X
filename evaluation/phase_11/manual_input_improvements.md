# Phase 11 — Manual Input Improvements (`Milestone 11.2`)

Implemented in `frontend/src/components/ml/MLInputForm.tsx` and `frontend/src/pages/MLPredictor.tsx`:

1. **Rainfall Intensity Quick-Fill (`#quick-rain-intensity`):**
   - Accepts uniform intensity in `mm/hr` (`0..6000 mm/hr`), converts via `intensity * 5 / 60` (`intensity / 12`) to `mm` per 5-minute increment, updates all 24 steps while keeping every individual step editable, and rejects negative/out-of-range values with an inline alert.
2. **Collapsible 24-Step Rainfall Editor:**
   - Expand/collapse toggle (`aria-expanded`) for the 24-step grid; displays **Total (mm)**, **Peak 5-min (mm & mm/hr)**, and **Avg Intensity (mm/hr)** even when collapsed.
3. **Depth-Above-Invert Helper (`#quick-depth-invert`):**
   - Converts `invert_elevation_m + depth_above_invert` using the selected node's verified `Model_01` invert elevation, updates all 7 water-level steps in absolute metres elevation, and displays `+depth m` live under each water-level input.
4. **Clear Non-Technical Labels:**
   - Displays sampling interval (`5 minutes`), rainfall (`mm per 5 min`), water level (`metres elevation`), and flow (`litres/second`).
