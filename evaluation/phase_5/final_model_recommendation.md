# DRAIN-X ML Flood Predictor — Phase 5: Final Model Selection & Deployment Recommendation

**Decision:** **CONDITIONAL HOLD — DO NOT APPROVE UNMODIFIED DEPLOYMENT FOR AUTONOMOUS ACTUATION.**  
**Recommended Action:** Retain `random_forest_default` and `hist_gb_regressor` as the **best available Phase 4 candidates**, but require targeted post-processing / calibration / operational gating (or model improvement) and explicit project-owner approval of acceptance criteria before Phase 6 deployment.

---

## 1. Comparison Against Phase 4 Candidates

All Phase 4 candidate models were compared on both validation (selection basis) and test (audit verification):

### 1.1 Classification Candidates

| Model | Thr | Val PR-AUC | Test PR-AUC | Test Brier | Test Detected Series | Test Useful `>= 30m` | Test FA Series |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `random_forest_default` *(Current)* | 0.15 | **0.3628** | 0.2358 | **0.0307** | **21/21** | **14/21** | 32/54 |
| `hist_gb_default` | 0.15 | 0.3543 | **0.2451** | 0.0330 | 21/21 | 14/21 | 36/54 |
| `hist_gb_balanced` | 0.90 | 0.3402 | 0.2425 | 0.1022 | 20/21 | 14/21 | 27/54 |
| `random_forest_balanced` | 0.90 | 0.3206 | 0.2270 | 0.0980 | 20/21 | 10/21 | **22/54** |
| `logistic_regression_default` | 0.10 | 0.2720 | 0.2019 | 0.0323 | 21/21 | 14/21 | 34/54 |

- **Classifier Decision:** **Keep `random_forest_default` over other Phase 4 candidates.** `hist_gb_default` has slightly higher test PR-AUC (`0.2451` vs. `0.2358`), but worse validation PR-AUC (`0.3543` vs. `0.3628`), worse Brier score (`0.0330` vs. `0.0307`), and **more** false-alarm series (`36/54` vs. `32/54`) with identical `>= 30`-min lead-time coverage (`14/21`). Balanced variants (`random_forest_balanced`, `hist_gb_balanced`) miss `1/21` crossing series (`20/21`) and produce poorly calibrated probabilities (`Brier ~0.10`).

### 1.2 Regression Candidates

| Model | Val MAE (min) | Val R² | Test MAE (min) | Test R² | Test Bias `5–30m` | Test Bias `90–120m` |
| --- | --- | --- | --- | --- | --- | --- |
| `hist_gb_regressor` *(Current)* | **23.59** | **0.2747** | 21.02 | 0.3616 | +20.20 min | -28.59 min |
| `random_forest_regressor` | 24.20 | 0.1841 | **20.23** | **0.3757** | +17.03 min | -26.29 min |
| `ridge_regression` | 26.09 | 0.1766 | 22.13 | 0.3648 | +25.74 min | -25.28 min |

- **Regressor Decision:** **Keep `hist_gb_regressor` over other Phase 4 candidates**, because it won on validation (`MAE = 23.59` vs. `24.20` min; `R² = 0.2747` vs. `0.1841`) and switching to `random_forest_regressor` based on test MAE would violate validation-only selection while failing to fix the `+17` to `+20` min late-prediction bias on urgent `5–30` min surcharges.

---

## 2. Is the Two-Stage Approach Operationally Acceptable?

**Not yet for autonomous actuation; conditionally usable only as an advisory early-warning indicator with safeguards.**

Reasons:
1. **False-Alarm Burden:** `32/54` (`59.3%`) of non-crossing test series (`6/9` non-crossing events) trigger false warnings at `thr=0.15`. Driving a physical diversion gate or pump from raw `thr=0.15` predictions would cause frequent unnecessary interventions.
2. **Short Lead Time on Fast-Rising Events:** `7/21` (`33.3%`) of test crossing series are warned `< 30` minutes before surcharge (`0/5` nodes in `event_79` warned `>= 30` min early).
3. **Misleading Regression Countdowns:** Presenting `+20.2` min late-biased TTF predictions during urgent `5–30` min surcharges as an exact countdown creates safety risk.
4. **Uncalibrated Probabilities:** Probabilities `>= 0.30` overstate true surcharge frequency by `11–56` percentage points.

---

## 3. Proposed Acceptance Criteria (Recommendations Requiring Project-Owner Approval)

The following criteria are **proposed recommendations only** (not pre-existing requirements) and require explicit project-owner sign-off before Phase 6:

1. **Useful Early-Warning Rate (`>= 30` min lead time):** Recommend requiring `>= 80%` of crossing `(event, node)` series warned at least `30` minutes before surcharge (currently `66.7%` test, `72.7%` val).
2. **False-Alarm Series Rate:** Recommend requiring `<= 25–30%` false-alarm rate on non-crossing series, potentially via temporal persistence (e.g., `2–3` consecutive steps `>= thr`) or threshold adjustment (currently `59.3%` test at single-step `thr=0.15`).
3. **Urgent-Range Regression Bias (`5–30` min):** Recommend requiring `|bias| <= 10` minutes on `5–30` min TTF, or replacing exact minute outputs with **coarse risk bands** (e.g., `Immediate <30m`, `Near-Term 30–60m`, `Watch 60–120m`) rather than a raw minute countdown.
4. **Probability Display Policy:** Do **not** display raw `RandomForestClassifier` probabilities as calibrated risk percentages unless post-hoc calibration (fitted on `validation`) reduces high-bin calibration error.
5. **Node 6 Policy:** Explicitly document Node 6 (`4` total crossing events in `Model_01`) as **advisory-only / excluded from autonomous actuation** until additional surcharge data are collected.

---

## 4. Recommended Next Steps Before Phase 6

1. **Await Project-Owner Decision** on the proposed acceptance criteria above.
2. **If Phase 5B/iteration is approved:**
   - Evaluate **consecutive-step persistence** (e.g., `2` or `3` consecutive 5-min predictions `>= thr`) on validation to reduce `59.3%` false-alarm series without sacrificing `>= 30`-min lead time.
   - Apply **post-hoc probability calibration** (isotonic or sigmoid on `validation`) if risk percentages will be shown on the dashboard.
   - Replace raw `hist_gb_regressor` minute countdowns with **coarse TTF bands** or a **physics-informed / hybrid TTC check** alongside the existing DRAIN-X TTC engine.
3. **Do not modify** `ml/models/selected/*`, `ml/processed/*`, backend endpoints, or frontend components until approval is granted.
