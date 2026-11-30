# Phase 11 — Input Visualization Report (`Milestone 11.4`)

Implemented in `frontend/src/components/ml/MLInputCharts.tsx` using `recharts`:

1. **120-Min Rainfall Profile (`BarChart`):**
   - Displays all 24 chronological 5-minute rainfall increments (`mm / 5 min`), updating immediately on preset selection, quick-fill, or manual step edits.
2. **30-Min Water-Level Trend (`LineChart`):**
   - Displays the 7 chronological 5-minute water-level observations (`m` elevation) alongside a dashed red `ReferenceLine` at the selected node's `surface_elevation_m` (`Surface` surcharge threshold).
3. **No Fabricated Data & Responsive Guard:**
   - Renders supplied historical inputs only; guards `typeof ResizeObserver !== 'undefined'` for non-DOM/jsdom environments and uses responsive 1-column (mobile) / 2-column (`lg`) grid layout with zero horizontal overflow.
