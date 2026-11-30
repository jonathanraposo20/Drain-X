# Phase 10.5 — User Experience & Design Audit

## 1. Strengths
- Clean, consistent SCADA dark theme (`bg-slate-900`, `font-mono`, `cyan/violet/amber` accents).
- Responsive grid layout across desktop (`1280x900`) and mobile (`390x844`) with zero horizontal overflow.
- Clear loading indicator (`Running isolated Phase 5.5 ML inference...`), duplicate-submission lock, Node 6 advisory banner, and session-only history with `Clear History`.

## 2. Prioritized UI/UX Improvement List
1. **P1 — Quick-Fill & Depth-Above-Invert Helper:** Replace raw 45-box intimidation with a collapsible 24-step rainfall grid + "Apply uniform intensity (mm/hr)" helper, and add a depth-above-invert (`m`) helper/readout next to absolute elevation (`m`).
2. **P1 — Scenario-Linked Hydraulic Previews:** When selecting `Light`, `Moderate`, or `Heavy Rain`, update water-level and flow histories from the matching `Model_01` training event and show a concise scenario summary.
3. **P2 — Input Trend Sparkline (`recharts`):** Render a compact 120-min rainfall bar chart and 30-min water-level vs. `surface_elevation_m` threshold line.
4. **P2 — Clear Stale Validation Errors on Edit:** Clear `validationError` as soon as the user modifies any input field.
5. **P2 — Metadata Load Status Indicator:** Surface a non-blocking warning if `GET /api/v1/ml/metadata` fails on mount.
6. **P3 — Keyboard & Accessibility Polish:** Add `aria-describedby` linking Node 6 advisory text and unit hints to form inputs.
