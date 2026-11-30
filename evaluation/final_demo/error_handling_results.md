# Task F — Error Handling & Edge-Case Results

| Test Case | Channel | Expected | Actual Observed | Status |
|---|---|---|---|---|
| Unsupported Node (`999`) | Live API `POST /api/v1/ml/predict` | HTTP `422` | HTTP `422` | **PASS** |
| Insufficient rainfall history (`len=20`) | Live API `POST /api/v1/ml/predict` | HTTP `422` | HTTP `422` | **PASS** |
| Node 6 advisory-only warning | Playwright Browser | Explicit Node 6 warning | `Node 6 Advisory-Only Warning:` banner visible | **PASS** |
| Already-surcharged (`wl=91.25 > 91.2053`) | Playwright Browser + API | `ALREADY SURCHARGED` | `ALREADY SURCHARGED` badge rendered, `ttf=null` | **PASS** |
| Negative rainfall (`-1`) | Playwright Browser | Client-side rejection | `All rainfall values must be finite numbers between 0 and 500 mm.` | **PASS** |
| Empty / NaN water level | Playwright Browser | Client-side rejection | `All water-level values must be finite numbers in meters.` | **PASS** |
| Backend unavailable | Playwright Browser (`audit_phase10_workflows.py`) | Graceful error, no fake result | `PREDICTION FAILED \| DRAIN-X backend service unavailable...` | **PASS** |
| Request timeout (15s `AbortController`) | Vitest (`mlPredictionService.test.ts`) | `408 ApiError` | `408` timeout error thrown | **PASS** |
