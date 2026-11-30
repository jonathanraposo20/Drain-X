# UrbanFloodBench `Model_01` — Exploratory Data Analysis (EDA) Report

## 1. Domain & Network Summary

- **Catchment:** `Model_01` — *Small Neighborhood Drainage - Beaver Lake* (HEC-RAS 6.7 Beta 4a coupled 1D-2D model, ~0.21 km², NAD83 StatePlane Tennessee FIPS 4100 Feet).
- **1D Subsurface Network:**
  - **17 nodes** (`Nodes_1D`): 6 junctions without drop inlets (`DMH-1..DMH-6`), 9 junctions with drop inlets (`INLET-1..INLET-9`), 1 culvert boundary opening (`CulvertIN-10`, `node_idx=7`), and 1 outfall (`BEAVER_LAKE`, `node_idx=16`).
  - **16 pipes/links** (`Links_1D`): circular (`shape=0.0`), diameters `1.25–2.50 ft`, lengths `12.86–237.41 ft`, Manning's `n = 0.02`, slopes `0.0148–0.1886`.
  - **16 1D–2D coupling connections** (`1d2d_connections.csv`).
- **2D Overland Mesh:**
  - **3,716 nodes** (`3,704` internal polygonal cells + `12` boundary nodes), **7,935** inter-cell 2D links.
  - Terrain elevation (`min_elevation` of internal cells): `292.93 ft` to `359.84 ft`.

---

## 2. Rainfall Characteristics (97 Events)

- **Spatial distribution:** Spatially uniform across all 3,704 internal 2D cells at every timestep (`0.0` at the 12 boundary nodes).
- **Total event rainfall (`total_rain_in`):**
  - Mean: `5.00 in` (std `1.34 in`)
  - Range: `2.72 in` (min) to `8.11 in` (max); Median: `4.83 in`
- **Peak 5-min rainfall intensity:**
  - `0.0341` to `0.4087 in/5min` (equivalent to `0.41` to `4.90 in/hr`).
- **Storm timing:**
  - Warm-up period before rainfall onset: `first_rain_ts` ranges from step `31` (2.58 hr) to step `61` (5.08 hr).
  - Active rainfall duration: primarily `3.0 hr` (26 events), `12.0 hr` (28 events), and `24.0 hr` (23 events), plus intermediate durations (`9.25–22.0 hr`, 20 events).

---

## 3. Hydraulic Response (1D & 2D)

- **1D Water Levels & Surcharge:**
  - At `t=0`, all 17 1D nodes start below `surface_elevation`.
  - Internal manholes/inlets that surcharge (`water_level >= surface_elevation`) across the 97 events:
    - `node_idx 10` (`INLET-4`): **35 / 97** events (36.1%)
    - `node_idx 9` (`INLET-3`): **34 / 97** events (35.1%)
    - `node_idx 2` (`DMH-3`): **31 / 97** events (32.0%)
    - `node_idx 11` (`INLET-5`): **25 / 97** events (25.8%)
    - `node_idx 6` (`INLET-1`): **4 / 97** events (4.1%)
  - Boundary/culvert nodes `7` (`CulvertIN-10`) and `16` (`BEAVER_LAKE`) exceed `surface_elevation` in **97 / 97** events.
- **1D Pipe Flows:**
  - Signed discharge ranges from `-0.179 ft³/s` (minor backflow) to `+46.599 ft³/s`.
- **2D Overland Depth (`water_level - min_elevation`):**
  - All 3,704 internal 2D cells start **completely dry** at `t=0` (`max = 0.000 ft`).
  - Peak 2D depth across events: `4.33 ft` (min) to `8.24 ft` (max), mean `6.14 ft`.
  - Number of 2D cells reaching `>= 0.5 ft`: `418` to `1,713` cells per event (mean `934` cells).
  - Number of 2D cells reaching `>= 1.0 ft`: `152` to `427` cells per event (mean `223` cells).
- **2D Inter-Cell Flows:**
  - Signed discharge ranges from `-56.994 ft³/s` to `+41.464 ft³/s`.

---

## 4. Generated Visualizations

All plots are saved in `evaluation/phase_2/plots/`:
- `01_water_level_distributions.png` — 1D node fill-ratio distribution across 10 sampled events.
- `02_rainfall_distributions.png` — Total rainfall accumulation histogram across all 97 events.
- `03_flow_distributions.png` — 1D pipe discharge distribution across 10 sampled events.
- `04_water_level_over_time.png` — 1D water surface elevation trajectories for `event_1` (`DMH-2`, `DMH-3`, `INLET-3`, `INLET-4`).
- `05_rainfall_vs_water_level.png` — Total event rainfall vs. count of 2D cells exceeding `0.5 ft` across all 97 events.
- `06_event_wise_trends.png` — Event-wise peak 2D depth across `event_1..event_97`.
- `07_missing_value_analysis.png` — Completeness audit across static and dynamic tables.
