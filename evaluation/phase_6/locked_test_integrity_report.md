# DRAIN-X Phase 6 — Locked Test Integrity & Artifact Verification Report

**Evaluation Date:** 2026-11-27  
**Git Commit Hash:** `f62bc4386211e66d47e56663c7c10576ee7dae0d`  
**Working Tree Status (Pre-Evaluation):** Untracked `datasets/`, `evaluation/`, `ml/` (no tracked source modified)

---

## 1. Frozen Configuration Verification

Inspected `ml/models/phase_5_5/selected/inference_config.json`, `classifier.joblib`, and `regressor.joblib`:

- **Classifier:** `RandomForestClassifier` (`rf_d8_l10`), `n_estimators=300`, `max_depth=8`, `min_samples_leaf=10`, uncalibrated serving score, frozen decision threshold `0.30`.
- **Regressor:** `TransformedTargetRegressor` wrapping `HistGradientBoostingRegressor` (`log1p(ttf - 5)` / `expm1(z) + 5`), clipped to `[5.0, 120.0]` minutes.
- **Temporal Persistence:** `min_consecutive = 1` (`k = 1`).
- **Node Policy:** Normal evaluation `2, 9, 10, 11`; Advisory-only `6`.
- **Feature Schema:** Exact 38 causal SI features matching `evaluation/phase_3/feature_dictionary.csv` in order (`feature_names_in_` verified on both models).

---

## 2. Partition & Row Count Integrity

| Partition | Independent Events | Overlap with Test |
| --- | --- | --- |
| Training | 67 | 0 |
| Validation | 15 | 0 |
| Test (Locked) | 15 | — |
| **Total** | **97** | **0** |

- **Test Classification Dataset (`ml/processed/test/classification_dataset.csv`):** `15,393` usable rows, `504` positive rows (`3.27%`), `14,889` negative rows — matches Phase 3/4/5 audit reports exactly.
- **Test Regression Dataset (`ml/processed/test/regression_ttf_dataset.csv`):** `504` positive rows (`ttf_minutes` in `[5.0, 120.0]`) — matches Phase 3/4/5 audit reports exactly.
- **Test Event IDs (15):** `event_10`, `event_12`, `event_13`, `event_22`, `event_30`, `event_31`, `event_36`, `event_53`, `event_60`, `event_61`, `event_63`, `event_66`, `event_72`, `event_79`, `event_96`.

---

## 3. Before-and-After SHA-256 Artifact Hashes

Full CSV in [artifact_hashes_before_after.csv](artifact_hashes_before_after.csv).

| Artifact | SHA-256 (Before & After Identical) | Match |
| --- | --- | --- |
| `ml/models/phase_5_5/selected/classifier.joblib` | `e41916c3f68a8bab9d18bebe417502dd35aabcab77463a050da5c32e963f0644` | **TRUE** |
| `ml/models/phase_5_5/selected/regressor.joblib` | `ee090c55411526188c75307503f13abcba96a618c1ee14d12cb9ce2c6e992a8d` | **TRUE** |
| `ml/models/phase_5_5/selected/inference_config.json` | `24f96377d80c12e92a80278ff1ab6847a0e4a24a38c7aa8d0a83674076e5c37b` | **TRUE** |
| `ml/models/selected/classifier.joblib` | `9e1efcf7c6779624b68f1df8f6c1b57c1b33ac1b0336ddcc3bfea8202b1a64c4` | **TRUE** |
| `ml/models/selected/regressor.joblib` | `609312e2062e9650baa2b82fbde14a52258d940f27d81ca524f7a8975e3c720d` | **TRUE** |
| `ml/processed/test/classification_dataset.csv` | `b8022a7bc9d13248227b8fb621a89d931bd4721da133282331fe353bce4444c5` | **TRUE** |
| `ml/processed/test/regression_ttf_dataset.csv` | `e45d48534c21a5e5ffd5cb6ee021e5940427f4686cbb1db2317e2bfd4ce545ca` | **TRUE** |
