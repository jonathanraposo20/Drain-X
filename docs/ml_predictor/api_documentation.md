# DRAIN-X Experimental ML Predictor — API Documentation

## Base Prefix
All endpoints are mounted under `/api/v1/ml`.

---

## 1. `GET /api/v1/ml/metadata`

Returns the frozen Phase 5.5 model metadata, supported node static parameters and reliability statuses, and training-derived rainfall presets.

### Response (`200 OK`)
- `model_version`: `"1.1.0-phase5.5"`
- `experimental_status`: `"CONDITIONAL_EXPERIMENTAL_INTEGRATION"`
- `prediction_horizon_minutes`: `120.0`
- `timestep_minutes`: `5.0`
- `classifier_threshold`: `0.3`
- `temporal_persistence_k`: `1`
- `regression_clip_bounds_minutes`: `[5.0, 120.0]`
- `supported_nodes`: List of nodes (`2`, `6`, `9`, `10`, `11`) with `invert_elevation_m`, `surface_elevation_m`, `node_depth_m`, `is_start_node`, and `reliability_status` (`NORMAL_EVALUATION` or `ADVISORY_ONLY`).
- `rainfall_presets`: List of 3 editable presets (`LIGHT_RAIN`, `MODERATE_RAIN`, `HEAVY_RAIN`) with 24 x 5-min `rain_inc_mm` values, source training `event_id`, and summary stats.

---

## 2. `POST /api/v1/ml/predict`

Runs isolated Phase 5.5 ML inference for a single 1D manhole using causal time-series history.

### Request Body (`MLPredictRequest`)
```json
{
  "node_id": 2,
  "scenario_label": "Moderate Rain",
  "timestep_minutes": 5.0,
  "rainfall_history_mm": [2.0743, 2.0743, "... (24 values total, 5-min increments)"],
  "water_level_history_m": [90.95, 91.02, 91.10, 91.20, 91.32, 91.45, 91.60],
  "outgoing_flow_history_lps": [12.0, 15.0, 18.5, 22.0, 26.0, 30.0, 34.5],
  "incoming_flow_history_lps": [14.0, 18.0, 22.0, 27.0, 32.0, 37.5, 43.0]
}
```

### Validation Rules
- `node_id`: Must be one of `[2, 6, 9, 10, 11]`.
- `timestep_minutes`: Must be `5.0`.
- `rainfall_history_mm`: Exactly **24** finite non-negative numbers (`>= 0.0`, `<= 500.0`) covering 120 minutes in chronological order.
- `water_level_history_m`: **7 to 24** finite numbers (meters) in chronological order covering at least the last 30 minutes (`t-30m` to `t`).
- `outgoing_flow_history_lps`: Same length as `water_level_history_m`, finite numbers (L/s).
- `incoming_flow_history_lps`:
  - **Required** for Junction nodes (`2`, `11`) with same length as `water_level_history_m`.
  - **Optional** for Start nodes (`6`, `9`, `10`, which have 0 incoming 1D pipes); if provided, all values must be `0.0`.

### Response (`200 OK`, `MLPredictResponse`)
```json
{
  "prediction_id": "ml-pred-...",
  "node_id": 2,
  "scenario_label": "Moderate Rain",
  "generated_at_utc": "2026-11-27T02:50:00+00:00",
  "experimental_status": "CONDITIONAL_EXPERIMENTAL_INTEGRATION",
  "threshold_status": "WARNING_ACTIVE",
  "warning_triggered": true,
  "ttf_minutes": 42.5,
  "risk_band": "HIGH",
  "advisory_classifier_score": 0.6142,
  "classifier_threshold": 0.3,
  "prediction_horizon_minutes": 120.0,
  "model_version": "1.1.0-phase5.5",
  "classifier_config": "rf_d8_l10",
  "regressor_config": "hist_gb_log1p_target",
  "node_reliability_status": "NORMAL_EVALUATION",
  "node_reliability_note": "Normal evaluation node in Phase 6 locked test.",
  "disclaimer": "Experimental ML prediction based on synthetic drainage simulation data. This result is advisory only and is not a real-world flood warning.",
  "limitations": [
    "Trained on one synthetic drainage network (UrbanFloodBench Model_01).",
    "Not validated on real-world drainage networks.",
    "Not validated on physical DRAIN-X hardware.",
    "Not approved for safety-critical decisions.",
    "Not connected to automatic pump or actuator control."
  ]
}
```

### Error Responses
- `422 Unprocessable Entity`: Invalid node ID, non-5-minute timestep, insufficient history length, missing `incoming_flow_history_lps` for junction nodes, non-finite values, or physically implausible readings.
- `503 Service Unavailable`: Frozen Phase 5.5 model artifacts unavailable or failed integrity verification (no stack traces or local filesystem paths exposed).
