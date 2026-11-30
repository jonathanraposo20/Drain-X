# Flood Time-to-Threshold (TTF) Feasibility Report — `Model_01`

## 1. Feasibility Verdict

**Verdict: FEASIBLE (with explicit engineering threshold definitions and censoring handling).**

`Model_01` provides complete, uninterrupted 5-minute time series of future 1D and 2D water surface elevations (`water_level`) across 97 independent synthetic storm events, enabling exact construction of:

$$\text{TTF}(t, i) = t_{\text{cross}}(i) - t_{\text{obs}}$$

---

## 2. Assessment Against the 7 Feasibility Criteria

1. **Future water-level time series available?**
   - **Yes.** All 97 events contain complete event trajectories (142 to 493 timesteps at exact 5-minute intervals) with 0 missing values.
2. **Can a meaningful flood threshold be established?**
   - **Yes**, for both 1D subsurface nodes and 2D overland cells, though the dataset does **not** ship a pre-computed `flood_label` or `threshold` column.
3. **Dataset-defined vs. engineering-defined threshold:**
   - **1D Nodes:** The dataset provides `surface_elevation` (ground level) and `invert_elevation` (`depth = surface_elevation - invert_elevation`). Crossing `water_level >= surface_elevation` is a physically grounded, dataset-supported definition of **manhole/inlet surface surcharge (overflow)**. A pre-surcharge warning threshold (e.g., `80%` of `depth`: `invert_elevation + 0.8 * depth`) is an engineering-defined early-warning threshold.
   - **2D Cells:** The dataset provides `min_elevation` (terrain floor). `depth_2d = water_level - min_elevation` is dry (`0.000 ft`) at `t=0` for all 3,704 internal cells. However, **surface flood depth thresholds** (e.g., `0.5 ft` / `15 cm` nuisance flooding or `1.0 ft` / `30 cm` hazard flooding) require an explicit engineering definition.
4. **Can individual nodes be monitored independently?**
   - **Yes**, with node-role filtering:
     - Out of 17 1D nodes, **9 internal active nodes** (`0, 1, 2, 3, 6, 8, 9, 10, 11, 12, 13` — 11 total active internal, of which `2, 6, 9, 10, 11` actually surcharge) respond dynamically to storms.
     - Nodes `4, 5, 14, 15` are flatlined in 96–97/97 events (inactive upstream branch).
     - Nodes `7` (`CulvertIN-10`) and `16` (`BEAVER_LAKE` outfall) are boundary/culvert nodes that surcharge in 97/97 events.
     - Individual 2D internal cells (`0..3703`) can also be monitored independently (418–1,713 cells reach `>= 0.5 ft` per event).
5. **Do enough threshold-crossing events exist?**
   - **Yes:**
     - **1D surface surcharge (`water_level >= surface_elevation`):**
       - Excluding boundary/culvert nodes `7` and `16`: **129 event-node crossings** across internal nodes `2` (31 events), `6` (4), `9` (34), `10` (35), `11` (25), with `TTF` from `t=0` ranging from `180 min` to `1,225 min`.
       - Including `7` and `16`: **323 / 1,649** event-node pairs cross `surface_elevation` (and **363 / 1,649** cross 80% depth).
     - **2D overland flooding (`depth_2d >= 0.5 ft`):**
       - **97 / 97** events have 418 to 1,713 internal cells crossing `0.5 ft` (tens of thousands of `(event, cell)` crossing trajectories).
6. **Censored / non-event observations:**
   - **Yes, right-censoring is essential.** In 1D internal nodes, ~64%–96% of events do *not* cross `surface_elevation` at a given node (e.g., `node 10` crosses in 35/97 events and does not cross in 62/97 events). Observations where no future crossing occurs within the prediction horizon $H$ (or before simulation end) must be treated as **right-censored / non-event** (`event_occurred = 0`, `ttf = NaN` or `> H`), rather than fabricating a numeric countdown.
7. **Do timestamps and sampling intervals support reliable TTF labels?**
   - **Yes.** Exact 5-minute resolution (`dt = 5 min`) with `TTF` spanning `160–1,685 min` (32–337 steps) provides ample temporal resolution and lead time for multi-step forecasting (e.g., 15–120 min horizons).

---

## 3. Proposed Target-Generation & Modeling Methodology (No Leakage)

- **Target formulation (Two-stage or Survival/Horizon-bounded):**
  - At observation time $t$ for node $i$, define lookahead horizon $H$ (e.g., $H = 120$ min = 24 steps):
    - Binary classification target: `will_cross_within_H` $\in \{0, 1\}$.
    - Conditional regression target (for positive crossings, or survival/censored regression): `TTF` $= (t_{\text{first\_cross}} - t) \in [5, H]$ minutes.
- **Strict leakage prevention:**
  - **Event-level splitting:** Split `event_1..event_97` into train / validation / test by **entire event ID** (never split timesteps of the same storm across train and test).
  - **Causal features only at time $t$:** Use only `<= t` observations:
    - Current water level, fill ratio `(wl - invert) / depth`, freeboard `surface_elevation - wl`.
    - Rising rate (`d(wl)/dt` over 5, 15, 30 min) and acceleration (`d²(wl)/dt²`).
    - Current & lagged rainfall (`rain_t`, cumulative rain over 15, 30, 60, 180 min).
    - Upstream/connected pipe flow (`flow_t`, `d(flow)/dt`) and static node/pipe attributes (`depth`, `diameter`, `slope`, `roughness`, `flow_accumulation`, `area`).
    - **Never** use storm total rainfall, storm duration, or future rainfall beyond $t$ as features.

---

## 4. Remaining Blockers / Engineering Decisions Required Before Phase 3

1. **Threshold specification:** Confirm whether Phase 3 should target **1D manhole surcharge** (`water_level >= surface_elevation` or `80% depth` on active internal nodes `2, 6, 9, 10, 11`), **2D overland depth** (`depth_2d >= 0.5 ft` / `1.0 ft`), or both.
2. **Prediction horizon $H$:** Agree on the operational lookahead window (e.g., 60 min or 120 min) for censoring/labeling.
3. **Unit convention:** Confirm whether the ML pipeline should train in native `Model_01` US customary units (`ft`, `in`, `ft³/s`) with an adapter layer, or convert to SI/metric (`cm`, `mm`, `L/min`) at preprocessing time.
