# UrbanFloodBench `Model_01` — Data Quality Report

## 1. Archive & Extraction Integrity

All archives in `C:\Drain-X\datasets\raw\Model_01\` were verified via Python `zipfile.ZipFile.testzip()` (full CRC-32 check across every entry) prior to extraction:

| Archive | Size (bytes) | Entries | CRC-32 Errors | Extracted Location |
|---|---:|---:|---:|---|
| `StaticFiles.zip` | 200,160 | 8 | 0 (`None`) | `datasets/processed/model_01/StaticFiles/` (7 files) |
| `Shapefiles.zip` | 556,795 | 31 | 0 (`None`) | `datasets/processed/model_01/Shapefiles/Shapefiles/` (29 files) |
| `DynamicFiles.zip` | 2,250,751,951 | 1,168 | 0 (`None`) | `datasets/processed/model_01/DynamicFiles/` (486 files; 584 `__MACOSX` / `._*` metadata entries skipped) |

Original archives in `C:\Drain-X\datasets\raw\` remain completely unmodified.

---

## 2. Completeness & Missing-Value Analysis

- **Dynamic files (all 97 events, 485 CSVs):**
  - `1d_nodes_dynamic_all.csv`: **0** missing values, **0** duplicate `(timestep, node_idx)` rows across 459,527 total rows.
  - `1d_edges_dynamic_all.csv`: **0** missing values, **0** duplicate `(timestep, edge_idx)` rows across 432,496 total rows.
  - `2d_nodes_dynamic_all.csv`: **0** missing values, **0** duplicate `(timestep, node_idx)` rows across 100,447,168 total rows.
  - `2d_edges_dynamic_all.csv`: **0** missing values, **0** duplicate `(timestep, edge_idx)` rows across 214,490,985 total rows.
  - `timesteps.csv`: **0** missing values across 27,031 total rows.
- **Static files (7 CSVs):**
  - 6 of 7 static CSVs have **0** missing values.
  - `2d_nodes_static.csv` has **12** missing values in `min_elevation` (out of 3,716 rows = 0.323%). These 12 rows are `node_idx` `3704..3715`, which are the **12 2D boundary nodes** (consistent with `README.pdf` Section 6: 3,704 internal cells + 12 boundary nodes, and `Mesh_2D.shp` having 3,704 polygons vs `Nodes_2D.shp` having 3,716 points).

---

## 3. Temporal Consistency & Sampling Frequency

- Every event (`event_1` through `event_97`) has **exact, uninterrupted 5-minute intervals** (`dt_consistent_5m = True` for 97/97 events).
- Event lengths fall into four discrete simulation durations:
  - `142` timesteps (11.75 hr): 10 events
  - `145` timesteps (12.00 hr): 20 events
  - `253` timesteps (21.00 hr): 43 events
  - `493` timesteps (41.00 hr): 24 events
- Note: Timestamps start at `2025-10-02 00:00:00` and are synthetic simulation clocks, not calendar-aligned historical storms.

---

## 4. Schema Discrepancies vs. `README.pdf`

Inspecting the actual extracted CSVs revealed important differences from `README.pdf` Section 8:
1. `1d_nodes_dynamic_all.csv` contains `water_level` only — **`inlet_flow` (1D-2D exchange) is NOT present** in `Model_01`.
2. `1d_edges_dynamic_all.csv` contains `flow` only — **`velocity` is NOT present**.
3. `2d_nodes_dynamic_all.csv` contains `rainfall` and `water_level` only — **`water_volume` is NOT present** (though 2D volume can be approximated from `(water_level - min_elevation) * area` or DEM depth-volume if needed).
4. `2d_edges_dynamic_all.csv` contains `flow` only — **`velocity` is NOT present**.
5. `DynamicFiles.zip` contains only `train/event_1..event_97` (no `test/` directory).

---

## 5. Physical & Hydraulic Anomalies / Edge Cases

1. **Sub-invert initial 1D water levels & flatlined upstream nodes:**
   - At `t=0`, several 1D nodes have `water_level < invert_elevation` (negative `water_level - invert_elevation` by `-0.07` to `-0.83 ft`), reflecting HEC-RAS dry-node initialization/interpolation.
   - Four upstream 1D nodes are hydraulically inactive (flatlined `max - min < 1e-5 ft`):
     - `node_idx 5` (`DMH-6`): flat in **97/97** events.
     - `node_idx 14` (`INLET-8`): flat in **97/97** events.
     - `node_idx 15` (`INLET-9`): flat in **97/97** events.
     - `node_idx 4` (`DMH-5`): flat in **96/97** events.
2. **Boundary & outfall 1D nodes:**
   - `node_idx 16` (`BEAVER_LAKE`, `External` outfall, `depth = 0.47 ft`, `base_area = 0.00`) and `node_idx 7` (`CulvertIN-10`, `Boundary` US Culvert opening, `depth = 0.49 ft`) exceed `surface_elevation` in **97/97** events. They must be treated as boundary/culvert nodes rather than internal manhole surcharge targets.
3. **2D boundary nodes (`3704..3715`):**
   - Have `rainfall = 0.0` at all timesteps and `min_elevation = NaN`. All **3,704 internal 2D cells** (`0..3703`) receive identical spatially uniform rainfall at every timestep.
4. **US Customary Units:**
   - All `Model_01` coordinates, elevations, depths, and lengths are in **feet** (`ft`), areas in `ft²`, flows in `ft³/s`, and rainfall in **inches per 5-minute step** (`in/5min`). Any integration with DRAIN-X (which uses `cm` and `L/min`) must apply explicit unit conversion.
