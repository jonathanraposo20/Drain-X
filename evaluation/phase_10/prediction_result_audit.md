# Phase 10.4 — Prediction Result Audit

## 1. Verified Display Elements (`MLPredictionResult.tsx` & `MLRiskIndicator.tsx`)
- **Coarse Risk Bands:**
  - `5–30 min` -> `URGENT` (rose)
  - `>30–60 min` -> `HIGH` (orange)
  - `>60–90 min` -> `MODERATE` (amber)
  - `>90–120 min` -> `LOW` (sky)
  - `NO_VALID_WARNING` (slate) and `ALREADY_SURCHARGED` (red) handled separately.
  - No green "safe" state is used.
- **Advisory TTF & Score:** Displays `~XX.X min` with `"Indicative clipped [5, 120] min estimate (not a guaranteed countdown)"` and uncalibrated score with `"Not a calibrated probability"`.
- **Node 6 Advisory-Only:** Displays explicit amber `Node 6 — Advisory-Only Status` alert banner.
- **Experimental Disclaimer & Limitations:** Prominently rendered in `MLModelInformation.tsx` and `MLPredictionResult.tsx`.
