# DRAIN-X Opt-In Live Supabase Cloud Validation Harness

Dedicated, fail-closed integration test suite for validating Milestone 2 (Migrations 004 & 005, PostgREST RPCs, private Supabase Storage `incident-evidence`, and Supabase Auth JWT RBAC) against an **explicitly approved disposable Supabase test project**.

---

## 1. Strict Isolation from Normal `pytest` & Application Code

- This directory uses its own [`pytest.ini`](pytest.ini) with `testpaths = .` and `pythonpath = ..`.
- [`backend/pytest.ini`](../pytest.ini) scopes normal test runs strictly to `testpaths = tests`, so running `pytest` from `backend/` **never collects or runs** anything under `live_cloud_tests/`.
- [`backend/tests/conftest.py`](../tests/conftest.py) contains an `autouse` fixture that forces `persistence_repo._is_configured = False`; keeping `live_cloud_tests/` outside `tests/` ensures that fixture is never loaded here.
- **Zero Application Imports in Runner Process (`SEC-AUD-01`):** The pytest runner process never imports `app.*` (`app.core.config`, `app.services.persistence_repository`, `app.services.media_sanitizer`, etc.), preventing `pydantic-settings` from reading `backend/.env`. Image generation decodes `raw_bytes` and applies pure-PIL EXIF transposition + re-encoding matching `app/services/media_sanitizer.py` byte-for-byte for PNG, JPEG, and WebP, while PostgREST RPCs / Storage endpoints run via standalone `LiveCloudRpcClient`.
- Managed FastAPI (`uvicorn`) subprocesses spawned by this suite run inside an isolated temporary directory with an allowlisted `RedactedEnv` (`build_isolated_backend_env` rejects arbitrary remote URLs), `stdin=DEVNULL`, `stdout=DEVNULL`, and `stderr` redirected to a disk file closed via `with open(...)`. All harness `httpx.Client` instances pass `trust_env=False` to block ambient proxy redirection.

---

## 2. Fail-Closed Safety Gate & Environment Variables

Live cloud tests (`@pytest.mark.live_cloud`) abort immediately via `SafetyGateError` unless **all** required environment variables are set explicitly in the shell (no `.env` file auto-loading):

| Variable | Required Value / Constraint | Secret? |
| :--- | :--- | :---: |
| `RUN_LIVE_SUPABASE_TESTS` | Must equal `"1"` | No |
| `CONFIRM_DISPOSABLE_SUPABASE_PROJECT` | Must equal `"YES_DISPOSABLE_NO_PRODUCTION_DATA"` | No |
| `EXPECTED_DISPOSABLE_SUPABASE_REF` | Exact lowercase alphanumeric project ref (`^[a-z0-9]{6,32}\Z`) | No |
| `SUPABASE_URL` | Exact origin `https://<EXPECTED_DISPOSABLE_SUPABASE_REF>.supabase.co` (no userinfo, port, path, empty/non-empty `?`/`#`, whitespace, or control chars; substring matches rejected) | No |
| `SUPABASE_KEY` | Disposable project anon public key (distinct from service-role key, length >= 20) | Sensitive |
| `SUPABASE_SERVICE_ROLE_KEY` | Disposable project service-role key (distinct from anon key, length >= 20) | **Secret** |
| `SUPABASE_AUTH_ENABLED` | Must equal `"True"` | No |
| `SUPABASE_STORAGE_BUCKET_INCIDENTS` | Must equal `"incident-evidence"` (preflight enforces private `public=false` and `5242880` byte / **5 MB** limit matching `config.py` `MAX_PHOTO_SIZE_BYTES`) | No |
| `PERSISTENCE_TIMEOUT_SEC` | Optional float in `0.5..20.0` (defaults to `"10.0"`) | No |
| `SUPABASE_JWT_SECRET` | Required if the disposable project signs user access tokens with `HS256` (optional for `ES256` JWKS) | **Secret** |
| `FORBIDDEN_SUPABASE_REFS` | Optional comma-separated list of project refs that must be refused even if passed | No |
| `ENVIRONMENT` | Optional; defaults to `"testing"`. Rejected if set to `"production"` | No |

> [!NOTE]
> `DRAINX_LIVE_API_BASE_URL` is **strictly forbidden** (`SEC-AUD-03`), including whitespace-only values. All live cloud tests must run against the local loopback managed Uvicorn server (`127.0.0.1`).

---

## 3. Centralized Secret Redaction & Pytest Output Sanitization (`SEC-AUD-02`)

- **Centralized `SecretRegistry`:** Registers every runtime credential literal (`SUPABASE_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_JWT_SECRET`, `DATABASE_URL`, generated temporary passwords, issued access tokens + JWT segments, and Supabase `refresh_token`s).
- **Opaque Wrappers:** Credentials use `SecretString` (redacting `__repr__`, `__str__`, and `__format__`), and header/env dictionaries use `RedactedHeaders` / `RedactedEnv`. `DisposableCloudConfig` stores `SecretString` fields and `LiveCloudRpcClient.__repr__` redacts keys.
- **No Chained Token Frames & Scrubbed Output:** `inspect_and_validate_issued_jwt` uses `raise ... from None` to prevent PyJWT byte-segment tracebacks, sensitive helpers set `__tracebackhide__ = True`, HTTP assertions omit raw `resp.text`, and `pytest_runtest_makereport` scrubs registered literals + patterns across **both** `rep.longrepr` and `rep.sections` (captured stdout/stderr/logs).

---

## 4. Disposable Test Identities, Lease Timing & Recovery Actor Contract

Each live run provisions five run-scoped Auth users via `/auth/v1/admin/users` (cleaned up only if matching strict RFC 4122 8-4-4-4-12 `UUID_PATTERN`) and acquires real Supabase-issued JWTs via `/auth/v1/token?grant_type=password` (zero synthetic JWTs):

| Identity | `app_metadata` Provisioned | Role in Test Suite |
| :--- | :--- | :--- |
| `citizen` | `{"role": "citizen"}` | Incident creation (`POST /incidents`), authenticated photo uploads, rejected-incident privacy denials. |
| `municipality` | `{"role": "municipality"}` | Incident verification, team/individual assignment, incident rejection, municipal photo & audit retrieval. |
| `assigned_worker` | `{"role": "worker", "team": "TEAM-ALPHA"}` | Photo upload/retrieval permitted for incidents assigned to `TEAM-ALPHA` or matching `sub`. |
| `unassigned_worker` | `{"role": "worker", "team": "TEAM-BETA"}` | Denied (`HTTP 403`) for `TEAM-ALPHA` incidents, except when individually assigned across teams (`SEC-AUD-07`). |
| `admin_recovery` | `{"role": "admin"}` | Calls `POST /api/v1/incidents/maintenance/recover-storage-cleanup` to recover expired cleanup leases. |

- `test_06` tests pre-expiry rejection (`HTTP 503`) **immediately** after initiating the admin cleanup lease, then computes remaining wait dynamically from PostgreSQL's own `expires_at - created_at` delta across both leases anchored to `time.monotonic()` (immune to host-vs-DB clock skew).
- Trusted backend recovery also validates `SYSTEM_RECOVERY_ACTOR_ID = "system-storage-recovery-worker"` (colon-free to align with `ACTOR_ID_PATTERN` and Migration 005 regex `^[A-Za-z0-9_@.-]{1,128}$`).

---

## 5. Cleanup & Database Immutability Policy (`SEC-AUD-04` & `SEC-AUD-05`)

- **Deterministic Pre-Registration:** The test harness registers each expected Storage object path in `RunResourceLedger` *immediately before* issuing any HTTP or direct Storage upload request; HTTP `404` on cleanup is treated as idempotently deleted.
- **Independent Guarded Teardown:** The `resource_ledger` session fixture owns Storage cleanup in its own guarded `finally` block (running even if `cloud_identities` is never requested), while `cloud_identities` runs Auth cleanup in an independently guarded `finally` block. All teardown exception strings are scrubbed before printing.
- **Cross-Checked Cleanup:** Storage cleanup verifies that every path matches `_CANONICAL_OBJECT_PATH_PATTERN` (`\Z` anchored) and belongs to an incident ID recorded in `self.incident_ids`.
- **Database Immutability Preserved:** Migrations `004` and `005` enforce append-only audit durability and immutable `ATTACHED` registry records. Delete the entire disposable Supabase project in the Supabase Dashboard after live validation.

---

## 6. PowerShell Execution Commands

All commands below assume working directory `C:\Users\jonathan raposo\OneDrive\Documents\DRAIN-X-CLEAN\backend`:

### A. Static Syntax & Bytecode Checks
```powershell
python -m py_compile `
  live_cloud_tests\__init__.py `
  live_cloud_tests\safety_gate.py `
  live_cloud_tests\resource_ledger.py `
  live_cloud_tests\auth_identities.py `
  live_cloud_tests\rpc_client.py `
  live_cloud_tests\conftest.py `
  live_cloud_tests\test_harness_safety_gate.py `
  live_cloud_tests\test_supabase_live_cloud_validation.py
```

### B. Offline Safety-Gate & Harness Unit Tests (Zero Network Calls)
```powershell
python -m pytest -c live_cloud_tests\pytest.ini live_cloud_tests -m harness_unit -v
```

### C. Dry-Run Mode (Verifies Collection Without Contacting Supabase)
```powershell
python -m pytest -c live_cloud_tests\pytest.ini live_cloud_tests --live-dry-run -v
```

### D. Fail-Closed Verification (Without Env Vars — Zero Network Calls)
```powershell
python -m pytest -c live_cloud_tests\pytest.ini live_cloud_tests -m live_cloud -k test_00 -v
```

### E. Confirm Normal `pytest` Suite Stays Isolated
```powershell
python -m pytest --collect-only -q
```
