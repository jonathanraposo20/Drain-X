# DRAIN-X Experimental ML Predictor — Input-to-38-Feature Mapping

## Design Decision: Approach C (Verified Static Node + Short Causal Time-Series)

The frozen Phase 5.5 models require **38 exact SI features** (`ml/models/phase_5_5/selected/inference_config.json`). A single instantaneous snapshot cannot compute lagged water-level rates/accelerations (30 min lookback) or 120-minute cumulative rainfall.

Therefore, the inference pipeline uses **Approach C**:
1. **Node Selection (`node_id` in `{2, 6, 9, 10, 11}`)** resolves the 15 verified static infrastructure attributes from `UrbanFloodBench Model_01` (`ml/src/data_loader.py` + `ml/src/feature_engineering.py`).
2. **24-Step Rainfall History (`rainfall_history_mm`, 120 min @ 5-min steps)** supplies `rain_inc_mm` and causal rolling sums up to `rain_cum_120m_mm`.
3. **7-to-24-Step Water-Level & Flow History (`>= 30` min @ 5-min steps)** supplies current values and causal 5-min, 15-min, and 30-min differences, rates, and acceleration.

No missing history is fabricated or zero-filled. For Start nodes (`6`, `9`, `10`) that have `in_pipe_count = 0`, `incoming_flow_lps` is structurally `0.0` per `ml/src/feature_engineering.py`.

## Exact Mapping to All 38 Features

| # | Feature Name | Category | Source / Causal Formula (at final step `t`) |
|---|---|---|---|
| 1 | `water_level_m` | Water Level | `water_level_history_m[t]` |
| 2 | `invert_elevation_m` | Static | Verified `Model_01` node attribute |
| 3 | `surface_elevation_m` | Static | Verified `Model_01` node attribute |
| 4 | `node_depth_m` | Static | Verified `Model_01` node attribute |
| 5 | `freeboard_m` | Water Level | `surface_elevation_m - water_level_m[t]` |
| 6 | `fill_ratio` | Water Level | `(water_level_m[t] - invert_elevation_m) / node_depth_m` |
| 7 | `wl_change_5m_m` | Water Level (Lag 1) | `water_level_m[t] - water_level_m[t-1]` |
| 8 | `wl_change_15m_m` | Water Level (Lag 3) | `water_level_m[t] - water_level_m[t-3]` |
| 9 | `wl_change_30m_m` | Water Level (Lag 6) | `water_level_m[t] - water_level_m[t-6]` |
| 10 | `wl_rate_15m_m_per_min` | Water Level (Lag 3) | `wl_change_15m_m[t] / 15.0` |
| 11 | `wl_accel_15m_m_per_min2` | Water Level (Lag 6) | `(wl_rate_15m_m_per_min[t] - wl_rate_15m_m_per_min[t-3]) / 15.0` |
| 12 | `rain_inc_mm` | Rainfall | `rainfall_history_mm[t]` |
| 13 | `rain_intensity_mm_hr` | Rainfall | `rain_inc_mm[t] * 12.0` |
| 14 | `rain_cum_15m_mm` | Rainfall (3 steps) | `sum(rainfall_history_mm[t-2 : t+1])` |
| 15 | `rain_cum_30m_mm` | Rainfall (6 steps) | `sum(rainfall_history_mm[t-5 : t+1])` |
| 16 | `rain_cum_60m_mm` | Rainfall (12 steps) | `sum(rainfall_history_mm[t-11 : t+1])` |
| 17 | `rain_cum_120m_mm` | Rainfall (24 steps) | `sum(rainfall_history_mm[t-23 : t+1])` |
| 18 | `outgoing_flow_lps` | Flow | `outgoing_flow_history_lps[t]` |
| 19 | `incoming_flow_lps` | Flow | `incoming_flow_history_lps[t]` (`0.0` for Start nodes) |
| 20 | `net_inflow_lps` | Flow | `incoming_flow_lps[t] - outgoing_flow_lps[t]` |
| 21 | `outgoing_flow_change_15m_lps` | Flow (Lag 3) | `outgoing_flow_lps[t] - outgoing_flow_lps[t-3]` |
| 22 | `outgoing_flow_change_30m_lps` | Flow (Lag 6) | `outgoing_flow_lps[t] - outgoing_flow_lps[t-6]` |
| 23 | `outgoing_flow_trend_15m_lps_per_min` | Flow (Lag 3) | `outgoing_flow_change_15m_lps[t] / 15.0` |
| 24 | `outgoing_flow_trend_30m_lps_per_min` | Flow (Lag 6) | `outgoing_flow_change_30m_lps[t] / 30.0` |
| 25 | `incoming_flow_change_15m_lps` | Flow (Lag 3) | `incoming_flow_lps[t] - incoming_flow_lps[t-3]` |
| 26 | `incoming_flow_change_30m_lps` | Flow (Lag 6) | `incoming_flow_lps[t] - incoming_flow_lps[t-6]` |
| 27–38 | `base_area_m2` .. `coupled_2d_flow_accum` | Static (12 cols) | Verified `Model_01` node/edge/2D attributes for `node_id` |

## Training-Derived Rainfall Presets

All 3 presets are extracted from 24-step (120-min) peak windows of **training-partition** events in `ml/processed/train/classification_dataset.csv` (never from validation or locked Phase 6 test events):

| Preset | Source Training Event | Training Quantile | 120-min Total (mm) | Peak 5-min Inc (mm) | Peak Intensity (mm/hr) |
|---|---|---|---|---|---|
| Light Rain | `event_35` | ~20th percentile | `27.686` | `1.2277` | `14.73` |
| Moderate Rain | `event_23` | ~50th percentile (median) | `44.958` | `3.2173` | `38.61` |
| Heavy Rain | `event_59` | ~88th percentile | `76.708` | `5.7573` | `69.09` |
