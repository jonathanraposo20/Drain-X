# DRAIN-X Phase 6 — Final Acceptance & Deployment Suitability Decision

**Decision:** **CONDITIONAL EXPERIMENTAL INTEGRATION**  
*(Acceptable only for a clearly labelled, non-operational / advisory demonstration with documented limitations; **NOT** approved for autonomous actuation or real-world deployment.)*

---

## 1. Technical Integrity Assessment — **PASS**

- Frozen Phase 5.5 artifacts (`classifier.joblib`, `regressor.joblib`, `inference_config.json`) loaded cleanly with exact 38-feature schema alignment.
- Target transformation (`log1p(ttf - 5)`), `[5.0, 120.0]` min clipping, `thr = 0.30`, `k = 1`, and Node 6 `advisory_only` policy matched the frozen specification.
- Test partition (`15` independent events, `15,393` classification rows, `504` positive/regression rows) had zero overlap with train/validation and identical before-and-after SHA-256 hashes across all 7 tracked files.

---

## 2. Predictive Performance Assessment

1. **Improvement Over Phase 4 on Locked Test:**
   - **False-Alarm Reduction:** Non-crossing false-alarm series dropped by **37.5% relative** (`59.3%` / `32/54` in Phase 4 -> **`37.0%` / `20/54`** in Phase 5.5), and false-positive rows fell from `456` to `284` (`Precision 0.2561 -> 0.3107`, `PR-AUC 0.2358 -> 0.2489`).
   - **Early-Warning Preservation:** Useful `>= 30`-minute warning rate remained **`14/21` (`66.7%`)** overall and **`14/20` (`70.0%`)** on normal-evaluation nodes `2, 9, 10, 11`, with **`20/20` (`100.0%`)** in-horizon detection on normal nodes.
   - **Urgent TTF Regression:** Overall MAE improved (`21.02 -> 19.75` min; `R² 0.3616 -> 0.3863`), and urgent `5–30` min MAE dropped from `20.79` min to **`15.01` min** (`MedAE 15.35 -> 7.25` min; bias `+20.20 -> +13.47` min).
2. **Remaining Operational Limitations:**
   - `37.0%` false-alarm series rate (`20/54` non-crossing series; `4/9` non-crossing events) is still too high for autonomous physical gate/pump actuation.
   - `7/21` (`33.3%`) crossing series still receive `< 30` min warning (notably `event_79`, where `0/5` nodes reached `>= 30` min).
   - Regression still exhibits regression-to-the-mean (`+13.47` min late bias on `5–30` min; `-34.34` min early bias on `90–120` min) and must not be shown as an exact countdown.
   - Node 6 (`1` test crossing event) was missed at `thr=0.30` and must remain **advisory-only**.
   - Single synthetic network (`UrbanFloodBench Model_01`); zero real-world or physical DRAIN-X hardware validation.

---

## 3. Conclusion

Select **Option 3: CONDITIONAL EXPERIMENTAL INTEGRATION**. The frozen Phase 5.5 model is suitable for an **advisory, clearly labelled ML experimental panel** in the DRAIN-X prototype (separate from the physics-based TTC engine), subject to:
1. Displaying **coarse TTF risk bands** rather than exact minute countdowns.
2. Displaying **uncalibrated advisory scores / warning tiers**, not verified flood probabilities.
3. Restricting **Node 6** to advisory-only status and **prohibiting autonomous actuator triggering** from ML outputs.
