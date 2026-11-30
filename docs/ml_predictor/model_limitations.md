# DRAIN-X Experimental ML Predictor — Model Limitations & Safety Disclosures

## Acceptance Status
**Phase 6 Decision:** `CONDITIONAL EXPERIMENTAL INTEGRATION`  
This module is an advisory experimental demonstration only. It is **not** approved for operational flood warnings or autonomous pump/gate control.

## Key Limitations (Observed in Phase 6 Locked Test)
1. **Single Synthetic Network:** Trained and evaluated exclusively on `UrbanFloodBench Model_01` synthetic simulation data with event-uniform rainfall.
2. **No Real-World or Hardware Validation:** Not validated on real-world urban drainage networks or on the physical DRAIN-X miniature hardware prototype.
3. **False-Alarm Rate:** In Phase 6 locked testing (`thr = 0.30`, `k = 1`), `37.0%` (`20/54`) of non-crossing series triggered at least one false warning (`Precision = 0.3107`).
4. **Early-Warning Misses:** `7/21` (`33.3%`) crossing series received `< 30` minutes warning lead time.
5. **Regression-to-the-Mean Bias:** TTF regression exhibits `+13.47` min late bias on `5–30` min cases and `-34.34` min early bias on `90–120` min cases (`MAE = 19.75` min overall). Predictions are therefore presented as **coarse TTF risk bands** (`URGENT`, `HIGH`, `MODERATE`, `LOW`), never as guaranteed exact countdowns.
6. **Uncalibrated Advisory Score:** The classifier score (`0.0–1.0`) is an uncalibrated Random Forest score (`rf_d8_l10`), **not** a calibrated real-world flood probability.
7. **Node 6 Advisory-Only Policy:** Node 6 had only `1` crossing event in the locked test partition and was missed at `thr = 0.30` (`0/1` detected). Node 6 is strictly restricted to `ADVISORY_ONLY` status.
8. **No Actuator Coupling:** Completely decoupled from DRAIN-X pumps, diversion gates, and the physics-based TTC engine.
