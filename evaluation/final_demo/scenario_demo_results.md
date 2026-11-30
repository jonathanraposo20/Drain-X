# Task C — Predefined Scenario Demo Results

All three scenarios were executed live in Playwright Chromium against `POST /api/v1/ml/predict` on **Node 2** with step `t (Now)` edited to `1.5 mm`:

| Scenario | Source Event | Node | Provenance Shown | HTTP | Actual TTF | Risk Band | Advisory Score | History Count | Status |
|---|---|---|---|---:|---|---|---|---|---|
| Light Rain | `event_35` (`train`) | 2 | Yes | 200 | `null` | `NO_VALID_WARNING` | `0.0045` | 1 | **PASS** |
| Moderate Rain | `event_23` (`train`) | 2 | Yes | 200 | `null` | `NO_VALID_WARNING` | `0.0929` | 2 | **PASS** |
| Heavy Rain | `event_59` (`train`) | 2 | Yes | 200 | `null` | `NO_VALID_WARNING` | `0.0930` | 3 | **PASS** |

*(Note: In `Model_01`, `event_35` and `event_23` did not surcharge, and `event_59` at `ts=63` was post-peak/draining slightly from `92.21 m` down to `91.84 m` vs. `92.38 m` surface elevation, so the frozen `rf_d8_l10` model at `thr=0.30` returned `NO_VALID_WARNING` directly from the submitted inputs.)*
