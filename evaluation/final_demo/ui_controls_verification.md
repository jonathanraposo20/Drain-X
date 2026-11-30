# Task E — UI Controls Verification

| Control | Test Action | Observed Result | Status |
|---|---|---|---|
| Rainfall quick-fill | Enter `24` mm/hr, click Apply | `rain-step-0` set to `2` mm (`24 * 5 / 60`) across 24 steps; edited to `3.0` | **PASS** |
| Collapsible rainfall editor | Click Hide / Show 24-Step Editor | Grid collapsed (`count=0`) and expanded (`count=1`) cleanly; Total/Peak/Avg shown | **PASS** |
| Depth-above-invert helper | Enter `0.5` m on Node 9 (`invert=90.8944`) | `Water Level t (Now)` updated to `91.3944` m | **PASS** |
| Input trend charts | Inspect `Input Trend Visualization` | `2` Recharts SVGs rendered (24-step rainfall BarChart + 7-step water-level LineChart with `Surface` line) | **PASS** |
| Prediction history | Check 4 entries, click `Clear History` | Cleared cleanly to `Session Prediction History (0)` | **PASS** |
