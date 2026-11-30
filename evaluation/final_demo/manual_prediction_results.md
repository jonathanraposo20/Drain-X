# Task D — Manual Prediction Demo Results

Executed live in Playwright Chromium against `POST /api/v1/ml/predict`:

- **Mode:** `Manual Input`
- **Selected Node:** **Node 9** (Start node; `Incoming Flow` row hidden and sent as `null`)
- **Manual Edit:** `Water Level t (Now) (m)` set to `91.35` m (rising toward `91.6473` m surface elevation)
- **HTTP Status:** `200 OK`
- **Actual TTF Response:** **`37.45` minutes**
- **Risk Band:** **`HIGH` (>30–60 min)**
- **Advisory Classifier Score:** **`0.3225`** (threshold `0.30`, uncalibrated)
- **History Count:** `4` (`Session Prediction History (4)`)
- **Status:** **PASS**
