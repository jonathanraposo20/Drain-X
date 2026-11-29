"""
DRAIN-X Opt-In Live Supabase Cloud Validation Harness.

Strictly isolated from the offline/mocked unit test suite under `backend/tests/`.
Never collects or runs during standard `pytest` invocations.
Requires explicit opt-in gates (`RUN_LIVE_SUPABASE_TESTS=1`, exact project ref,
and explicit disposable confirmation) before performing any network operation.
"""
