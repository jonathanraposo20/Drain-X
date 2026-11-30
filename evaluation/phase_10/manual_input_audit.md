# Phase 10.1 — Manual Input Functionality Audit

## 1. Inspected Controls (`frontend/src/components/ml/MLInputForm.tsx`)

| Input Group | Count | Unit | Bounds / Validation | Matches Backend? |
|---|---:|---|---|---|
| `1D Manhole Node ID` (`#ml-node-select`) | 1 | ID | `{2, 6, 9, 10, 11}` | Yes |
| `24-Step Rainfall History` (`#rain-step-0..23`) | 24 | `mm` (5-min inc) | Finite, `[0, 500]` | Yes |
| `Water Level` (`t-30m..t`) | 7 | `m` (elevation) | Finite; backend checks `[invert - 1.0, surface + 10.0]` | Yes |
| `Outgoing Flow` (`t-30m..t`) | 7 | `L/s` | Finite | Yes |
| `Incoming Flow` (`t-30m..t`, Junctions `2, 11` only) | 0 or 7 | `L/s` | Finite; hidden & sent as `null` for Start nodes `6, 9, 10` | Yes |

## 2. Findings
- **Correctness:** All raw inputs map 1:1 to `MLPredictRequest` (`timestep_minutes: 5.0` fixed), with zero 38-feature exposure and zero fabricated observations.
- **Gap (P1-02 — High Friction):** Up to 45 individual numeric boxes must be edited manually; water level requires absolute elevation (`90.41–93.62 m`) rather than offering a depth-above-invert helper, and there is no quick-fill intensity helper for the 24 rainfall steps.
- **Gap (P2-02 — Stale Error Banner):** `validationError` in `MLPredictor.tsx` is not cleared when the user edits a corrected input value; it only clears on submit or node/scenario change.
