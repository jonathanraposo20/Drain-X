# DRAIN-X ML Flood Predictor — Phase 5.5 Final Refinement Recommendation

**Evaluation Basis:** Training (`67` events) and Validation (`15` events) ONLY. The `15`-event Test partition remains **locked and untouched**.

---

## Summary Decisions

1. **Were meaningful improvements achieved?**  
   **Yes — modest, operationally meaningful improvements on validation**, primarily in false-alarm reduction (`49.1% -> 35.8%` false-alarm non-crossing series), row precision (`0.3779 -> 0.4887`), and urgent `5–30` min TTF bias (`+25.26 -> +18.83` min). However, fundamental dataset-level limits (small event count, regression-to-the-mean, and Node 6 sparsity) remain.

2. **Recommended Classifier:**  
   **`rf_d8_l10`** (`RandomForestClassifier(n_estimators=300, max_depth=8, min_samples_leaf=10)`), frozen at `ml/models/phase_5_5/selected/classifier.joblib` (validation `PR-AUC = 0.3671` vs. original `0.3628`).

3. **Recommended Regressor:**  
   **`hist_gb_log1p_target`** (`HistGradientBoostingRegressor` with `log1p(ttf - 5)` target transform), frozen at `ml/models/phase_5_5/selected/regressor.joblib` (validation `MAE = 22.20` min vs. original `23.59` min; `5–30` min bias `+18.83` vs. `+25.26` min). Outputs must be clipped to `[5.0, 120.0]` min and presented as **coarse risk bands** rather than exact minute countdowns.

4. **Recommended Decision Threshold:**  
   **`0.30`** (validation-selected), which preserves `72.7%` (`16/22`) `>= 30`-min useful warning rate and `21/21` (`100%`) detection on normal nodes `2, 9, 10, 11` while cutting false-alarm series from `26/53` (`49.1%`) to `19/53` (`35.8%`).

5. **Is Temporal Persistence Recommended?**  
   **No (`min_consecutive = 1` at `thr = 0.30`).** At `thr >= 0.15`, multi-step persistence (`k = 2, 3, 4`) reduces false alarms only slightly (`35.8% -> 30.2%`) while costing `5–15` minutes of lead time and dropping `>= 30`-min warning coverage from `72.7%` to `31.8%–63.6%`.

6. **Is Probability Calibration Justified?**  
   **Not for user-facing flood percentages.** Event-grouped isotonic calibration achieved `Brier = 0.02381` (vs. `0.02382` uncalibrated) and slightly worse `PR-AUC` (`0.3618` vs. `0.3671`). Both `Config E` (uncalibrated) and `Config F` (isotonic) are preserved, and probabilities must be treated internally as **advisory model scores**, not real-world flood probabilities.

7. **Node Eligibility Policy:**  
   - **Eligible for normal model output:** Nodes **`2, 9, 10, 11`** (`18–23` training crossing events each; `100%` validation detection at `thr=0.30`).  
   - **Advisory-only (excluded from autonomous actuation):** Node **`6`** (`2` training crossing events, `1` validation crossing event, `0.0632` validation PR-AUC, missed at `thr=0.30`).

8. **Readiness for Final Locked Test Evaluation:**  
   **Yes.** All Phase 5.5 artifacts are frozen in `ml/models/phase_5_5/selected/` (`inference_config.json`), all `22` Phase 3, Phase 4, and Phase 5.5 automated tests pass, and `ml/processed/test/*` and `ml/models/selected/*` remain completely untouched.

---

**Stopping here per Phase 5.5 protocol.** Awaiting explicit approval before running the one-time final locked test evaluation or proceeding to Phase 6 (API & deployment preparation).
