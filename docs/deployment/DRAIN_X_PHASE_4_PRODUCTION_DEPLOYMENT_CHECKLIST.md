# DRAIN-X Phase 4 Production Deployment Checklist

**Document Version:** 1.0.0  
**Phase:** Phase 4 Production Rollout  
**Applicable Branches:** `feat/phase-3-supabase-photo-storage` / `main`  
**Target Infrastructure:**  
- **Database & Storage:** Supabase Cloud (Managed PostgreSQL 15+, Supabase Auth, Supabase Storage)  
- **Backend Service:** Render Web Service (FastAPI / Uvicorn, Python 3.12)  
- **Frontend SPA:** Vercel (React 18, TypeScript, Vite)  

> **IMPORTANT DISCLAIMER:**  
> This checklist documents the required configuration and execution steps. It does **NOT** represent that cloud resources are currently provisioned or that database migrations have been executed against remote production infrastructure. All steps below must be carried out in the respective cloud dashboards prior to serving production traffic.

---

## 1. Cloud Architecture Overview

```
                        [ Public Internet / Clients ]
                                     |
           +-------------------------+-------------------------+
           |                                                   |
     HTTPS Requests                                      HTTPS / WSS
           v                                                   v
+-----------------------+                           +-----------------------+
|  Vercel Frontend SPA  |                           |  Render FastAPI Core  |
|  (React + TS + Vite)  |                           |  (1 Worker Process)   |
|  - Static Assets CDN  |                           |  - /api/v1 REST       |
|  - SPA Rewrites       |                           |  - /stream WebSocket  |
+-----------------------+                           +-----------------------+
           |                                                   |
           | Authenticate via Anon Key                         | PostgREST & Storage
           v                                                   v
+---------------------------------------------------------------------------+
|                              Supabase Cloud                               |
|  - Auth Service (ES256 JWKS / Asymmetric Validation)                      |
|  - PostgreSQL Database (Migrations 001–008, RLS, Triggers)                |
|  - Private Storage Bucket: 'incident-evidence' (Signed URLs)              |
+---------------------------------------------------------------------------+
```

---

## 2. Supabase Cloud Prerequisites (Must be completed FIRST)

### A. Private Storage Bucket Creation
- **Bucket Identifier:** `incident-evidence`
- **Visibility:** **PRIVATE** (Public bucket toggle must be **OFF**).
- **Access Model:** All access to incident photos is mediated by the backend through short-lived signed URLs (`/storage/v1/object/sign/incident-evidence/...`) with strict role-based authorization.
- **Verification:** In the Supabase Dashboard under **Storage**, verify that bucket `incident-evidence` exists and is marked private.

### B. Database Migration Sequence Verification
The application requires the complete, canonical schema introduced across migrations `001` through `008`. In earlier phases (P0.9.0), only migrations `001`–`003` were formally applied.

**Required Execution Sequence:**
1. `database/migrations/001_initial_schema.sql` (Base tables, drainage sections, sensors)
2. `database/migrations/002_devices_and_mode_history.sql` (Device registry, mode tracking)
3. `database/migrations/003_supabase_rls_and_security.sql` (Core RLS policies)
4. `database/migrations/004_incident_audits_and_triage.sql` (Incidents, immutable audits, municipal triage RPCs)
5. `database/migrations/005_incident_photo_storage_registry_and_rpcs.sql` (Storage registry, photo cleanup RPCs)
6. `database/migrations/006_rate_limiting.sql` (Rate limit table, counter RPC)
7. `database/migrations/007_duplicate_incident_detection.sql` (Duplicate links, scan outbox queue, review RPCs)
8. `database/migrations/008_actuator_directive_audits.sql` (23-column immutable directive audit ledger)

*Note: Migrations must be executed sequentially via the Supabase SQL Editor or Supabase CLI. Do not run partial or draft migration files.*

---

## 3. Render Backend Configuration Checklist

### A. Instance & Worker Topology
- **Instance Count:** **Exactly 1 Instance** (No horizontal multi-replica autoscaling).
- **Worker Concurrency:** **Exactly 1 Worker (`--workers 1`)**.
- **Reason:** The backend orchestrates process-local in-memory state:
  - `IncidentStreamManager`: Monotonic sequence ordering (`_current_seq_id`), role-projected connection registry, and in-memory replay buffer.
  - `DirectiveAuditOutboxWorker`: Bounded outbox drain loop with circuit breaker probe synchronization.
  - Multiple workers or replicas would result in partitioned WebSockets, sequence number collisions, and split-brain outbox retry loops.

### B. Health & Orchestrator Probes
- **Health Check Path:** `/api/v1/health/liveness`
- **Why NOT `/api/v1/health/ready`?**  
  `/api/v1/health/ready` actively probes Supabase PostgREST connectivity and returns HTTP 503 during database network blips. If used as Render's container health check, any transient cloud blip would cause Render to forcefully restart the backend, dropping in-memory state and causing a boot crash loop. `/api/v1/health/liveness` verifies that the ASGI event loop is alive and accepting requests.

### C. Proxy Trust & Networking (`RATE_LIMIT_TRUSTED_PROXIES`)
- **Current Default:** Empty `[]` (Trusts only direct peer IP, ignores spoofable forwarding headers).
- **Warning:** Do **NOT** pass `--forwarded-allow-ips='*'` to Uvicorn. This would allow external clients to spoof arbitrary client IPs by supplying forged `X-Forwarded-For` headers.
- **Verification Required:** Once Render provisions the service, inspect internal headers from Render's reverse proxy. If Render routes traffic via a documented internal subnet (e.g. `10.0.0.0/8`), configure `RATE_LIMIT_TRUSTED_PROXIES='["10.0.0.0/8"]'` in Render's environment settings. DRAIN-X's internal parser safely peels trusted proxies from right to left to locate the true client hop.

### D. Render Environment Variables Inventory

| Variable Name | Required? | Secret? | Render Manifest Status | Notes & Constraints |
| :--- | :---: | :---: | :---: | :--- |
| `ENVIRONMENT` | **YES** | No | `value: production` | Triggers strict fail-closed configuration validation. |
| `DEBUG` | **YES** | No | `value: "false"` | Disables debug tracing and interactive docs in production. |
| `SYSTEM_MODE` | **YES** | No | `value: SIMULATION` | Operating mode (`SIMULATION`, `PHYSICAL`, or `SAFE_HOLD`). |
| `SUPABASE_AUTH_ENABLED` | **YES** | No | `value: "true"` | Enforces JWT verification on all protected endpoints. |
| `RATE_LIMIT_ENABLED` | **YES** | No | `value: "true"` | Enables API and incident rate limiting. |
| `RATE_LIMIT_STORAGE_BACKEND` | **YES** | No | `value: database` | Enforces shared PostgREST persistence for rate limits. |
| `SUPABASE_URL` | **YES** | No | `sync: false` | Set to your Supabase project HTTPS URL (`https://<ref>.supabase.co`). |
| `SUPABASE_KEY` | Optional | No | `sync: false` | Supabase public `anon` key. |
| `SUPABASE_SERVICE_ROLE_KEY` | **YES** | **SECRET** | `sync: false` | Supabase private `service_role` key. **Never expose publicly.** |
| `SUPABASE_JWT_SECRET` | Optional | **SECRET** | `sync: false` | Legacy HS256 secret ($\ge 16$ chars). Optional if using ES256 JWKS. |
| `RATE_LIMIT_KEY_PEPPER` | **YES** | **SECRET** | `sync: false` | Cryptographic pepper for rate limit key hashing ($\ge 16$ chars). |
| `DEVICE_INGEST_API_KEY` | **YES** | **SECRET** | `sync: false` | Secret API key for IoT/ESP32 telemetry ingestion ($\ge 8$ chars). |
| `ADDITIONAL_CORS_ORIGINS` | **YES** | No | `sync: false` | Comma-separated list containing production Vercel domain (`https://<project>.vercel.app`). |
| `RATE_LIMIT_TRUSTED_PROXIES` | Optional | No | Undefined | Configure after verifying Render proxy ingress IP CIDR. |

---

## 4. Vercel Frontend Configuration Checklist

### A. Routing & Security Headers
- **`frontend/vercel.json`** is configured with SPA rewrite `/(.*) -> /index.html`.
- Security headers enabled:
  - `X-Content-Type-Options: nosniff`
  - `X-Frame-Options: DENY`
  - `X-XSS-Protection: 1; mode=block`
  - `Referrer-Policy: strict-origin-when-cross-origin`

### B. Vercel Environment Variables Inventory

| Variable Name | Required? | Secret? | Browser Exposed? | Value Description |
| :--- | :---: | :---: | :---: | :--- |
| `VITE_API_BASE_URL` | **YES** | No | **YES** | Full HTTPS URL of Render backend (`https://<render-service>.onrender.com`). |
| `VITE_WS_BASE_URL` | **YES** | No | **YES** | Full WSS URL of Render backend (`wss://<render-service>.onrender.com`). |
| `VITE_SUPABASE_URL` | **YES** | No | **YES** | Supabase project URL (`https://<ref>.supabase.co`). |
| `VITE_SUPABASE_ANON_KEY` | **YES** | No | **YES** | Public Supabase `anon` key. |

> **CRITICAL SECURITY WARNING:**  
> **NEVER** set `SUPABASE_SERVICE_ROLE_KEY` or any service-role token in Vercel environment variables. Any variable prefixed with `VITE_` is bundled into client JavaScript and publicly accessible in browser developer tools.

### C. Resolving the Route Blackhole Risk
If `VITE_API_BASE_URL` is omitted in Vercel:
- The frontend defaults to relative `/api/v1/...`.
- Vercel's rewrite rule routes all unmatched requests to `/index.html`.
- API calls return HTML instead of JSON, resulting in silent application failures.
- **Rule:** `VITE_API_BASE_URL` and `VITE_WS_BASE_URL` must be explicitly configured in the Vercel Project Settings before triggering the deployment build.

---

## 5. Operational Limitations & Failure Guarantees

### A. Volatile Directive Audit Outbox
- The actuator directive outbox (`_directive_audits_outbox`) is a bounded in-memory buffer (capacity: 500 events).
- If Supabase is unreachable, events accumulate in memory and are retried via exponential backoff.
- **Fail-Closed Invariant:** When the outbox reaches 500 events, `set_gate_directive` raises `DirectiveAuditOutboxFullError`, halting new actuator commands rather than executing unaudited directives.
- **Durability Limitation:** In-memory events **do not survive a container restart or crash**. Durable audit guarantees begin only after events are persisted to PostgreSQL table `actuator_directive_audits`.

### B. Realtime Incident Stream Disconnection Behavior
- The incident stream is a backend-authoritative WebSocket managed by `IncidentStreamManager`.
- If the backend restarts, the new process generates a fresh `instance_id`.
- Reconnecting clients present their previous `last_instance_id`. If it does not match, the server emits `RESYNC_REQUIRED`.
- The frontend client automatically intercepts `RESYNC_REQUIRED` and triggers a full REST queue refresh (`GET /api/v1/incidents/queue/municipal`) before resuming streaming.
