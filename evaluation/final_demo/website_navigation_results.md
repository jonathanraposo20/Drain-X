# Task B — Website Navigation & Responsiveness Results

**Browser:** Playwright Chromium (Headless)

| Check | Result | Notes |
|---|---|---|
| Open DRAIN-X homepage (`http://127.0.0.1:5173/`) | **PASS** | `ML Model` nav button visible |
| Navigate to `/ml-predictor` | **PASS** | URL updated to `/ml-predictor`, page rendered |
| Browser refresh on `/ml-predictor` | **PASS** | `DRAIN-X ML Flood Predictor` remained accessible |
| Desktop responsiveness (`1280x900`) | **PASS** | `desktop_overflow = false` |
| Mobile responsiveness (`390x844`) | **PASS WITH NOTE** | Page usable, but `mobile_overflow = true` (minor horizontal scroll from header switcher / 7-step table) |
| Uncaught browser page errors | **PASS** | `page_errors = []` (0 errors) |
