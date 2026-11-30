# DRAIN-X ML Flood Predictor — Phase 5.5 Initial Audit

**Phase:** 5.5 — Targeted Model Refinement and Optimization (Initial Audit)  
**Status:** Initial audit complete; awaiting remainder of Phase 5.5 instructions (prompt truncated at Section 4B).  
**Test Partition Lock:** Enforced — `ml/processed/test/*` was **not** read or evaluated in this audit.

---

## 1. Original Selected Artifacts & Schema Verification

| Artifact | Status | Details |
| --- | --- | --- |
| `ml/models/selected/classifier.joblib` | **Verified** | `sklearn.pipeline.Pipeline(['preprocess', 'model'])` (`RandomForestClassifier`, `n_estimators=300`, `max_depth=10`, `min_samples_leaf=5`), `selected_threshold=0.15`, `version=1.0.0`. |
| `ml/models/selected/regressor.joblib` | **Verified** | `sklearn.pipeline.Pipeline(['preprocess', 'model'])` (`HistGradientBoostingRegressor`, `learning_rate=0.03`, `max_leaf_nodes=15`, `min_samples_leaf=10`), `clip_bounds_minutes=[5.0, 120.0]` (applied externally), `version=1.0.0`. |
| 38-Feature Schema Alignment | **Verified** | `feature_names_in_` and metadata `feature_schema` on both selected models match `evaluation/phase_3/feature_dictionary.csv` (38 causal SI features) in exact order. |
| Candidate Model Schemas | **Verified** | All 7 candidate classifiers and 4 candidate regressors in `ml/models/candidate/` share the exact same 38-feature schema (`schema_match=True`). |

---

## 2. Training & Validation Partitions (Test Locked)

- **Training Partition (`ml/processed/train/`):** `67` events, `80,076` classification rows (`2,064` positives / `2.58%`), `2,064` regression rows.
- **Validation Partition (`ml/processed/validation/`):** `15` events (`event_11`, `event_3`, `event_39`, `event_41`, `event_58`, `event_69`, `event_7`, `event_71`, `event_74`, `event_75`, `event_77`, `event_8`, `event_81`, `event_90`, `event_94`), `17,133` classification rows (`528` positives / `3.08%`), `528` regression rows.
- **Event Overlap (Train vs. Validation):** `0` overlapping events.
- **Test Partition (`ml/processed/test/`):** Locked (`15` events); untouched during Phase 5.5 experimentation.

---

## 3. Baseline Performance Summary (from Phase 4 & Phase 5 Reports)

- **Selected Classifier (`random_forest_default`, `thr=0.15`):**
  - Validation: `PR-AUC=0.3628`, `ROC-AUC=0.9197`, `Precision=0.3779`, `Recall=0.3106`, `F1=0.3410`, `Brier=0.0239`, `ECE=0.0095`, `22/22` crossing series detected, `16/22` (`72.7%`) `>= 30`-min warnings, `26/53` (`49.1%`) false-alarm non-crossing series.
  - Phase 5 Test Baseline (for reference only): `PR-AUC=0.2358`, `ROC-AUC=0.8832`, `Precision=0.2561`, `Recall=0.3115`, `F1=0.2811`, `Brier=0.0307`, `14/21` (`66.7%`) `>= 30`-min warnings, `32/54` (`59.3%`) false-alarm non-crossing series, overconfident probabilities `>= 0.30`.
- **Selected Regressor (`hist_gb_regressor`):**
  - Validation: `MAE=23.59` min, `RMSE=29.48` min, `Median AE=19.38` min, `R²=0.2747`, `Bias=+2.19` min.
  - Phase 5 Test Baseline (for reference only): `MAE=21.02` min, `RMSE=27.66` min, `R²=0.3616`, severe regression-to-the-mean (`+20.20` min bias on `5–30` min; `-28.59` min bias on `90–120` min).
