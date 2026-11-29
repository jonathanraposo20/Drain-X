"""
Opt-in genuine Supabase Cloud integration test suite for DRAIN-X Milestone 2.

Exercises real TCP HTTP requests against FastAPI, real Supabase Auth JWT tokens,
real PostgREST RPCs & tables, and real Supabase Storage objects against an
explicitly approved disposable Supabase test project.

ZERO mocks. Must NEVER execute without the safety gate passing.
"""

from __future__ import annotations

import hashlib
import time
import urllib.parse
from typing import Any, Mapping, Optional

import httpx
import pytest

from live_cloud_tests.auth_identities import (
    SYSTEM_RECOVERY_ACTOR_ID,
    IdentityBundle,
    ProvisionedIdentity,
)
from live_cloud_tests.conftest import find_free_tcp_port
from live_cloud_tests.resource_ledger import (
    LeaseTimingRecord,
    RunResourceLedger,
    compute_remaining_lease_wait_sec,
)
from live_cloud_tests.rpc_client import LiveCloudRpcClient, LiveCloudStorageError
from live_cloud_tests.safety_gate import (
    REQUIRED_BUCKET_ALLOWED_MIME_TYPES,
    REQUIRED_BUCKET_MAX_SIZE_BYTES,
    DisposableCloudConfig,
    RedactedHeaders,
)

pytestmark = pytest.mark.live_cloud


def _service_headers(config: DisposableCloudConfig) -> RedactedHeaders:
    __tracebackhide__ = True
    raw_key = config.supabase_service_role_key.expose()
    return RedactedHeaders(
        {
            "apikey": raw_key,
            "Authorization": f"Bearer {raw_key}",
        }
    )


def _authed_request(
    http_client: httpx.Client,
    method: str,
    url: str,
    *,
    identity: Optional[ProvisionedIdentity] = None,
    config_service: Optional[DisposableCloudConfig] = None,
    config_anon: Optional[DisposableCloudConfig] = None,
    idempotency_key: Optional[str] = None,
    extra_headers: Optional[Mapping[str, str]] = None,
    **kwargs: Any,
) -> httpx.Response:
    """Execute an HTTP request using opaque `RedactedHeaders` so no secret dict hits test locals."""
    __tracebackhide__ = True
    header_data: dict[str, str] = {}
    if config_service is not None:
        raw_svc = config_service.supabase_service_role_key.expose()
        header_data["apikey"] = raw_svc
        header_data["Authorization"] = f"Bearer {raw_svc}"
    elif config_anon is not None:
        raw_anon = config_anon.supabase_key.expose()
        header_data["apikey"] = raw_anon
        header_data["Authorization"] = f"Bearer {raw_anon}"

    if identity is not None:
        header_data["Authorization"] = f"Bearer {identity.access_token.expose()}"
    if idempotency_key is not None:
        header_data["Idempotency-Key"] = idempotency_key
    if extra_headers:
        for k, v in extra_headers.items():
            header_data[str(k)] = str(v)

    redacted = RedactedHeaders(header_data)
    return http_client.request(method, url, headers=redacted.to_raw_dict(), **kwargs)


def _create_live_incident(
    http_client: httpx.Client,
    live_api_base_url: str,
    ledger: RunResourceLedger,
    label: str,
) -> dict[str, Any]:
    __tracebackhide__ = True
    resp = http_client.post(
        f"{live_api_base_url}/api/v1/incidents",
        json={
            "category": "DRAIN_BLOCKAGE",
            "description": f"Live cloud validation [{ledger.run_id}] {label}",
            "latitude": 15.4920,
            "longitude": 73.8185,
            "severity": "HIGH",
            "source": "CITIZEN",
            "reporter_name": f"Cloud Test {ledger.run_id}",
        },
    )
    assert resp.status_code == 201, f"Failed creating incident: HTTP {resp.status_code}"
    body = resp.json()
    inc_id = body["id"]
    ledger.record_incident(inc_id)
    return body


def _upload_photos_http(
    http_client: httpx.Client,
    live_api_base_url: str,
    incident_id: str,
    files_payload: list[tuple[str, tuple[str, bytes, str]]],
    *,
    identity: Optional[ProvisionedIdentity] = None,
    idempotency_key: Optional[str] = None,
) -> httpx.Response:
    __tracebackhide__ = True
    return _authed_request(
        http_client,
        "POST",
        f"{live_api_base_url}/api/v1/incidents/{incident_id}/photos",
        identity=identity,
        idempotency_key=idempotency_key,
        files=files_payload,
    )


def _query_registry_row(
    http_client: httpx.Client,
    config: DisposableCloudConfig,
    object_path: str,
) -> dict[str, Any]:
    __tracebackhide__ = True
    encoded = urllib.parse.quote(object_path, safe="")
    resp = _authed_request(
        http_client,
        "GET",
        f"{config.supabase_url}/rest/v1/storage_object_registry?object_path=eq.{encoded}&select=*",
        config_service=config,
    )
    assert resp.status_code == 200, f"PostgREST registry query failed: HTTP {resp.status_code}"
    rows = resp.json()
    assert isinstance(rows, list) and len(rows) == 1, (
        f"Expected 1 registry row for {object_path}, got {len(rows) if isinstance(rows, list) else type(rows).__name__}"
    )
    return rows[0]


def _query_idempotency_row(
    http_client: httpx.Client,
    config: DisposableCloudConfig,
    idempotency_key: str,
    scope: str = "incident_attachment",
) -> dict[str, Any]:
    __tracebackhide__ = True
    resp = _authed_request(
        http_client,
        "GET",
        f"{config.supabase_url}/rest/v1/api_idempotency_keys"
        f"?idempotency_key=eq.{urllib.parse.quote(idempotency_key, safe='')}"
        f"&scope=eq.{urllib.parse.quote(scope, safe='')}&select=*",
        config_service=config,
    )
    assert resp.status_code == 200, f"PostgREST idempotency query failed: HTTP {resp.status_code}"
    rows = resp.json()
    assert isinstance(rows, list) and len(rows) == 1, (
        f"Expected 1 idempotency row, got {len(rows) if isinstance(rows, list) else type(rows).__name__}"
    )
    return rows[0]


def _query_cleanup_op_row(
    http_client: httpx.Client,
    config: DisposableCloudConfig,
    cleanup_id: str,
) -> dict[str, Any]:
    __tracebackhide__ = True
    encoded = urllib.parse.quote(cleanup_id, safe="")
    resp = _authed_request(
        http_client,
        "GET",
        f"{config.supabase_url}/rest/v1/storage_cleanup_operations?cleanup_id=eq.{encoded}&select=*",
        config_service=config,
    )
    assert resp.status_code == 200, f"PostgREST cleanup op query failed: HTTP {resp.status_code}"
    rows = resp.json()
    assert isinstance(rows, list) and len(rows) == 1, (
        f"Expected 1 cleanup operation row, got {len(rows) if isinstance(rows, list) else type(rows).__name__}"
    )
    return rows[0]


def _assert_private_photo_headers(resp: httpx.Response, expected_mime: str) -> None:
    __tracebackhide__ = True
    assert resp.headers.get("X-Content-Type-Options") == "nosniff"
    assert resp.headers.get("Cache-Control") == "private, no-store, max-age=0"
    assert resp.headers.get("Pragma") == "no-cache"
    vary = resp.headers.get("Vary", "")
    assert "Authorization" in vary
    assert resp.headers.get("Content-Type", "").lower().startswith(expected_mime)


def test_00_preflight_schema_and_private_bucket(
    cloud_config: DisposableCloudConfig,
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
) -> None:
    """Verify field_teams seed data, private Storage bucket enforcement, and RPC role denial."""
    teams_resp = _authed_request(
        live_http_client,
        "GET",
        f"{cloud_config.supabase_url}/rest/v1/field_teams?is_active=eq.true&select=team_id,name,is_active",
        config_service=cloud_config,
    )
    assert teams_resp.status_code == 200, f"Teams query failed: HTTP {teams_resp.status_code}"
    team_ids = {t["team_id"] for t in teams_resp.json()}
    assert {"TEAM-ALPHA", "TEAM-BETA"}.issubset(team_ids)

    # Storage bucket must exist, be private (public=false), and enforce 5MB (5242880 B) limit
    bucket_resp = _authed_request(
        live_http_client,
        "GET",
        f"{cloud_config.supabase_url}/storage/v1/bucket/{cloud_config.bucket_name}",
        config_service=cloud_config,
    )
    assert bucket_resp.status_code == 200, f"Bucket verification failed: HTTP {bucket_resp.status_code}"
    bucket_info = bucket_resp.json()
    assert bucket_info.get("public") is False, "CRITICAL: Bucket must be private (public=false)"
    assert bucket_info.get("file_size_limit") == REQUIRED_BUCKET_MAX_SIZE_BYTES
    allowed_mimes = bucket_info.get("allowed_mime_types")
    assert isinstance(allowed_mimes, list), (
        "Bucket must explicitly restrict allowed_mime_types to JPEG, PNG, and WebP."
    )
    normalized_mimes = {str(m).strip().lower() for m in allowed_mimes if isinstance(m, str)}
    assert normalized_mimes == REQUIRED_BUCKET_ALLOWED_MIME_TYPES, (
        f"Bucket allowed_mime_types mismatch: expected {sorted(REQUIRED_BUCKET_ALLOWED_MIME_TYPES)}, "
        f"got {sorted(normalized_mimes)}"
    )

    # Unauthenticated / anon access to Storage objects must be rejected
    anon_resp = live_http_client.get(
        f"{cloud_config.supabase_url}/storage/v1/object/public/{cloud_config.bucket_name}/test.jpg"
    )
    assert anon_resp.status_code in (400, 403, 404)

    # RPC permission check: anon key calling reserve_photo_attachment_rpc must be rejected
    anon_rpc = _authed_request(
        live_http_client,
        "POST",
        f"{cloud_config.supabase_url}/rest/v1/rpc/reserve_photo_attachment_rpc",
        config_anon=cloud_config,
        extra_headers={"Content-Type": "application/json"},
        json={
            "p_idempotency_key": "cld_preflight_0001",
            "p_scope": "incident_attachment",
            "p_actor_id": "anon-actor",
            "p_incident_id": "INC-00000000",
            "p_request_fingerprint": "a" * 64,
            "p_object_paths": ["INC-00000000/sha256_00.jpg"],
            "p_lease_owner": "req_lease_0000",
            "p_lease_sec": 60,
        },
    )
    assert anon_rpc.status_code in (401, 403, 404)

    # Authenticated citizen token must also be denied direct RPC access (service_role only)
    citizen_resp = _authed_request(
        live_http_client,
        "POST",
        f"{cloud_config.supabase_url}/rest/v1/rpc/reserve_photo_attachment_rpc",
        config_anon=cloud_config,
        identity=cloud_identities.citizen,
        extra_headers={"Content-Type": "application/json"},
        json={
            "p_idempotency_key": "cld_preflight_0002",
            "p_scope": "incident_attachment",
            "p_actor_id": cloud_identities.citizen.user_id,
            "p_incident_id": "INC-00000000",
            "p_request_fingerprint": "b" * 64,
            "p_object_paths": ["INC-00000000/sha256_01.jpg"],
            "p_lease_owner": "req_lease_0001",
            "p_lease_sec": 60,
        },
    )
    assert citizen_resp.status_code in (401, 403, 404)


def test_01_citizen_incident_upload_reservation_finalization_and_storage_state(
    cloud_config: DisposableCloudConfig,
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    live_repo: LiveCloudRpcClient,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
) -> None:
    """Verify full citizen incident creation, mandatory Idempotency-Key, real RPCs, and real Storage bytes."""
    incident = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "upload")
    inc_id = incident["id"]

    raw_bytes, sanitized_bytes, expected_mime, expected_ext, expected_sha256 = make_unique_image("JPEG")
    canonical_filename = f"sha256_{expected_sha256}{expected_ext}"
    expected_path = f"{inc_id}/{canonical_filename}"

    # Pre-register expected deterministic canonical path before issuing upload request (SEC-AUD-04)
    resource_ledger.record_storage_object(expected_path)

    # Cloud mode strictly requires Idempotency-Key header
    missing_key_resp = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("hazard.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
    )
    assert missing_key_resp.status_code == 400

    # Authenticated citizen upload with valid Idempotency-Key
    idem_key = resource_ledger.make_idempotency_key("t01")
    resource_ledger.record_idempotency_key(idem_key)
    upload_resp = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("hazard.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_key,
    )
    assert upload_resp.status_code == 200, f"Upload failed: HTTP {upload_resp.status_code}"
    updated_inc = upload_resp.json()
    assert expected_path in updated_inc["photos"]

    # Verify real PostgREST storage_object_registry row
    reg_row = _query_registry_row(live_http_client, cloud_config, expected_path)
    assert reg_row["incident_id"] == inc_id
    assert reg_row["bucket"] == "incident-evidence"
    assert reg_row["status"] == "ATTACHED"
    assert reg_row["active_claim_count"] == 0
    assert reg_row["verified_sha256"] == expected_sha256
    assert reg_row["verified_mime"] == expected_mime

    # Verify real PostgREST api_idempotency_keys row
    key_row = _query_idempotency_row(live_http_client, cloud_config, idem_key)
    assert key_row["status"] == "COMPLETED"
    assert key_row["incident_id"] == inc_id

    # Verify exact bytes exist in real Supabase Storage bucket
    downloaded = live_repo.download_incident_photo(expected_path, incident_id=inc_id)
    assert downloaded is not None
    dl_bytes, dl_mime = downloaded
    assert hashlib.sha256(dl_bytes).hexdigest() == expected_sha256
    assert dl_bytes == sanitized_bytes
    assert dl_mime.lower().startswith(expected_mime)


def test_02_municipal_and_worker_retrieval_tenancy_and_security_headers(
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
) -> None:
    """Verify municipal/assigned-worker retrieval, unassigned-worker denial (403), cross-team individual assignment."""
    # Team assignment scenario
    inc_team = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "team_tenancy")
    inc_id = inc_team["id"]

    raw_bytes, sanitized_bytes, expected_mime, expected_ext, expected_sha256 = make_unique_image("PNG")
    canonical_filename = f"sha256_{expected_sha256}{expected_ext}"
    expected_path = f"{inc_id}/{canonical_filename}"

    # Pre-register storage object before upload (SEC-AUD-04)
    resource_ledger.record_storage_object(expected_path)

    idem_key = resource_ledger.make_idempotency_key("t02_team")
    resource_ledger.record_idempotency_key(idem_key)
    up_resp = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("drain.png", raw_bytes, "image/png"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_key,
    )
    assert up_resp.status_code == 200

    # Municipal officer verifies and assigns to TEAM-ALPHA
    ver_resp = _authed_request(
        live_http_client,
        "POST",
        f"{live_api_base_url}/api/v1/incidents/{inc_id}/verify",
        identity=cloud_identities.municipality,
        json={"notes": "Verified for live team tenancy check"},
    )
    assert ver_resp.status_code == 200

    assign_resp = _authed_request(
        live_http_client,
        "POST",
        f"{live_api_base_url}/api/v1/incidents/{inc_id}/assign",
        identity=cloud_identities.municipality,
        json={
            "assigned_to": "TEAM-ALPHA",
            "assignment_type": "TEAM",
            "reason": "Assign to Team Alpha for live cloud verification",
        },
    )
    assert assign_resp.status_code == 200
    assert assign_resp.json()["assigned_team_id"] == "TEAM-ALPHA"

    photo_url = f"{live_api_base_url}/api/v1/incidents/{inc_id}/photos/{canonical_filename}"

    # 1. Municipal retrieval -> 200 + strict headers + byte-for-byte SHA-256
    muni_get = _authed_request(
        live_http_client, "GET", photo_url, identity=cloud_identities.municipality
    )
    assert muni_get.status_code == 200
    _assert_private_photo_headers(muni_get, expected_mime)
    assert muni_get.content == sanitized_bytes
    assert hashlib.sha256(muni_get.content).hexdigest() == expected_sha256

    # 2. Assigned worker (TEAM-ALPHA) retrieval -> 200 + strict headers + byte-for-byte SHA-256
    worker_get = _authed_request(
        live_http_client, "GET", photo_url, identity=cloud_identities.assigned_worker
    )
    assert worker_get.status_code == 200
    _assert_private_photo_headers(worker_get, expected_mime)
    assert worker_get.content == sanitized_bytes

    # 3. Unassigned worker (TEAM-BETA) denied 403 on retrieval and upload
    unassigned_get = _authed_request(
        live_http_client, "GET", photo_url, identity=cloud_identities.unassigned_worker
    )
    assert unassigned_get.status_code == 403

    raw_extra, _, _, ext_extra, sha_extra = make_unique_image("JPEG")
    expected_extra_path = f"{inc_id}/sha256_{sha_extra}{ext_extra}"
    # Pre-register canonical path before request so an unexpected 200 regression cannot leak objects (SEC-AUD-04-V3)
    resource_ledger.record_storage_object(expected_extra_path)
    deny_idem_key = resource_ledger.make_idempotency_key("t02_deny")
    resource_ledger.record_idempotency_key(deny_idem_key)
    unassigned_post = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("unauth.jpg", raw_extra, "image/jpeg"))],
        identity=cloud_identities.unassigned_worker,
        idempotency_key=deny_idem_key,
    )
    assert unassigned_post.status_code == 403

    # 4. Individual worker assignment scenario:
    # Assign incident belonging to TEAM-ALPHA to unassigned_worker (from TEAM-BETA) individually (SEC-AUD-07)
    inc_indiv = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "indiv_tenancy")
    indiv_id = inc_indiv["id"]
    raw_i, sanitized_i, mime_i, ext_i, sha_i = make_unique_image("WEBP")
    fn_i = f"sha256_{sha_i}{ext_i}"
    expected_indiv_path = f"{indiv_id}/{fn_i}"

    # Pre-register storage object before upload (SEC-AUD-04)
    resource_ledger.record_storage_object(expected_indiv_path)

    idem_i = resource_ledger.make_idempotency_key("t02_ind")
    resource_ledger.record_idempotency_key(idem_i)
    up_i = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        indiv_id,
        [("files", ("drain.webp", raw_i, "image/webp"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_i,
    )
    assert up_i.status_code == 200

    # Assign team to TEAM-ALPHA but individual worker to unassigned_worker (TEAM-BETA member)
    assign_i = _authed_request(
        live_http_client,
        "POST",
        f"{live_api_base_url}/api/v1/incidents/{indiv_id}/assign",
        identity=cloud_identities.municipality,
        json={
            "assigned_to": "TEAM-ALPHA",
            "assignment_type": "INDIVIDUAL",
            "assigned_worker_id": cloud_identities.unassigned_worker.user_id,
            "reason": "Direct cross-team individual worker dispatch for live verification",
        },
    )
    assert assign_i.status_code == 200
    indiv_url = f"{live_api_base_url}/api/v1/incidents/{indiv_id}/photos/{fn_i}"

    # unassigned_worker (TEAM-BETA) now possesses individual worker access -> 200 + strict checks
    indiv_get = _authed_request(
        live_http_client, "GET", indiv_url, identity=cloud_identities.unassigned_worker
    )
    assert indiv_get.status_code == 200
    _assert_private_photo_headers(indiv_get, mime_i)
    assert indiv_get.content == sanitized_i

    # assigned_worker (TEAM-ALPHA) continues to possess team-based access -> 200
    assert (
        _authed_request(
            live_http_client, "GET", indiv_url, identity=cloud_identities.assigned_worker
        ).status_code
        == 200
    )

    # 5. Canonical filename on legacy filename-only route strictly rejected with 404
    legacy_resp = _authed_request(
        live_http_client,
        "GET",
        f"{live_api_base_url}/api/v1/incidents/photos/{canonical_filename}",
        identity=cloud_identities.municipality,
    )
    assert legacy_resp.status_code == 404


def test_03_rejected_incident_privacy_restrictions(
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
) -> None:
    """Verify REJECTED incident photos return 404 to non-supervisors and 200 to municipality."""
    inc = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "rejected")
    inc_id = inc["id"]

    raw_bytes, sanitized_bytes, expected_mime, expected_ext, expected_sha256 = make_unique_image("JPEG")
    canonical_filename = f"sha256_{expected_sha256}{expected_ext}"
    expected_path = f"{inc_id}/{canonical_filename}"

    # Pre-register storage object before upload (SEC-AUD-04)
    resource_ledger.record_storage_object(expected_path)

    idem_key = resource_ledger.make_idempotency_key("t03_rej")
    resource_ledger.record_idempotency_key(idem_key)
    up_resp = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("rej.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_key,
    )
    assert up_resp.status_code == 200

    rej_resp = _authed_request(
        live_http_client,
        "POST",
        f"{live_api_base_url}/api/v1/incidents/{inc_id}/reject",
        identity=cloud_identities.municipality,
        json={"reason": "Rejected duplicate report for live privacy check"},
    )
    assert rej_resp.status_code == 200
    assert rej_resp.json()["status"] == "REJECTED"

    photo_url = f"{live_api_base_url}/api/v1/incidents/{inc_id}/photos/{canonical_filename}"

    assert live_http_client.get(photo_url).status_code == 404
    assert _authed_request(live_http_client, "GET", photo_url, identity=cloud_identities.citizen).status_code == 404
    assert _authed_request(live_http_client, "GET", photo_url, identity=cloud_identities.assigned_worker).status_code == 404

    muni_resp = _authed_request(
        live_http_client, "GET", photo_url, identity=cloud_identities.municipality
    )
    assert muni_resp.status_code == 200
    _assert_private_photo_headers(muni_resp, expected_mime)
    assert muni_resp.content == sanitized_bytes

    # Terminal REJECTED incident forbids additional photo uploads
    raw_extra, _, _, ext_extra, sha_extra = make_unique_image("JPEG")
    expected_extra_path = f"{inc_id}/sha256_{sha_extra}{ext_extra}"
    # Pre-register canonical path before request so an unexpected 200 regression cannot leak objects (SEC-AUD-04-V3)
    resource_ledger.record_storage_object(expected_extra_path)
    late_idem_key = resource_ledger.make_idempotency_key("t03_late")
    resource_ledger.record_idempotency_key(late_idem_key)
    blocked_upload = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("late.jpg", raw_extra, "image/jpeg"))],
        identity=cloud_identities.municipality,
        idempotency_key=late_idem_key,
    )
    assert blocked_upload.status_code == 400


def test_04_duplicate_idempotency_key_retries(
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
) -> None:
    """Verify repeating an upload with the same Idempotency-Key is idempotent with zero extra audits."""
    inc = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "idem_retry")
    inc_id = inc["id"]

    raw_bytes, _, _, expected_ext, expected_sha256 = make_unique_image("JPEG")
    expected_path = f"{inc_id}/sha256_{expected_sha256}{expected_ext}"

    # Pre-register storage object before upload (SEC-AUD-04)
    resource_ledger.record_storage_object(expected_path)

    idem_key = resource_ledger.make_idempotency_key("t04_retry")
    resource_ledger.record_idempotency_key(idem_key)

    r1 = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("retry.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_key,
    )
    assert r1.status_code == 200
    assert r1.json()["photos"] == [expected_path]

    r2 = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("retry.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_key,
    )
    assert r2.status_code == 200
    assert r2.json()["photos"] == r1.json()["photos"]

    audits_resp = _authed_request(
        live_http_client,
        "GET",
        f"{live_api_base_url}/api/v1/incidents/{inc_id}/audit",
        identity=cloud_identities.municipality,
    )
    assert audits_resp.status_code == 200
    attach_events = [a for a in audits_resp.json() if a["action"] == "ATTACH_PHOTOS"]
    assert len(attach_events) == 1


def test_05_same_image_attached_to_separate_incidents(
    cloud_config: DisposableCloudConfig,
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
) -> None:
    """Verify identical image content attached to two separate incidents stays isolated per incident."""
    inc_a = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "shared_a")["id"]
    inc_b = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "shared_b")["id"]

    raw_bytes, sanitized_bytes, expected_mime, expected_ext, expected_sha256 = make_unique_image("JPEG")
    filename = f"sha256_{expected_sha256}{expected_ext}"
    path_a = f"{inc_a}/{filename}"
    path_b = f"{inc_b}/{filename}"

    # Pre-register both deterministic storage objects before uploads (SEC-AUD-04)
    resource_ledger.record_storage_object(path_a)
    resource_ledger.record_storage_object(path_b)

    idem_a = resource_ledger.make_idempotency_key("t05_a")
    idem_b = resource_ledger.make_idempotency_key("t05_b")
    resource_ledger.record_idempotency_key(idem_a)
    resource_ledger.record_idempotency_key(idem_b)

    res_a = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_a,
        [("files", ("same.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_a,
    )
    assert res_a.status_code == 200
    assert res_a.json()["photos"] == [path_a]

    res_b = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_b,
        [("files", ("same.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_b,
    )
    assert res_b.status_code == 200
    assert res_b.json()["photos"] == [path_b]

    reg_a = _query_registry_row(live_http_client, cloud_config, path_a)
    reg_b = _query_registry_row(live_http_client, cloud_config, path_b)
    assert reg_a["status"] == "ATTACHED" and reg_a["incident_id"] == inc_a
    assert reg_b["status"] == "ATTACHED" and reg_b["incident_id"] == inc_b

    dl_a = _authed_request(
        live_http_client,
        "GET",
        f"{live_api_base_url}/api/v1/incidents/{inc_a}/photos/{filename}",
        identity=cloud_identities.municipality,
    )
    dl_b = _authed_request(
        live_http_client,
        "GET",
        f"{live_api_base_url}/api/v1/incidents/{inc_b}/photos/{filename}",
        identity=cloud_identities.municipality,
    )
    assert dl_a.status_code == 200 and dl_a.content == sanitized_bytes
    assert dl_b.status_code == 200 and dl_b.content == sanitized_bytes
    _assert_private_photo_headers(dl_a, expected_mime)
    _assert_private_photo_headers(dl_b, expected_mime)

    # Legacy route refuses ambiguous/canonical lookup
    assert (
        _authed_request(
            live_http_client,
            "GET",
            f"{live_api_base_url}/api/v1/incidents/photos/{filename}",
            identity=cloud_identities.municipality,
        ).status_code
        == 404
    )


def _setup_pending_cleanup_target(
    live_http_client: httpx.Client,
    live_api_base_url: str,
    cloud_config: DisposableCloudConfig,
    cloud_identities: IdentityBundle,
    live_repo: LiveCloudRpcClient,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
    tag: str,
    lease_sec: int = 15,
) -> tuple[str, str, str, str, str, LeaseTimingRecord]:
    """Create, reserve, pre-register, upload, verify, and initiate a cleanup lease."""
    __tracebackhide__ = True
    inc_id = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, tag)["id"]
    _, img_bytes, mime, ext, sha = make_unique_image("JPEG")
    fn = f"sha256_{sha}{ext}"
    obj_path = f"{inc_id}/{fn}"
    idem = resource_ledger.make_idempotency_key(f"t06_{tag}")
    lease = resource_ledger.make_request_lease()
    clean_id = resource_ledger.make_cleanup_id(f"t06_{tag}")
    fp = hashlib.sha256(f"{cloud_identities.citizen.user_id}:{inc_id}:{obj_path}".encode()).hexdigest()

    resource_ledger.record_idempotency_key(idem)
    resource_ledger.record_cleanup_id(clean_id)

    live_repo.reserve_photo_attachment_sync(
        idempotency_key=idem,
        scope="incident_attachment",
        actor_id=cloud_identities.citizen.user_id,
        incident_id=inc_id,
        request_fingerprint=fp,
        object_paths=[obj_path],
        lease_owner=lease,
        lease_sec=lease_sec,
    )

    # Pre-register storage object before direct upload (SEC-AUD-04)
    resource_ledger.record_storage_object(obj_path)
    live_repo.upload_incident_photo_sync(inc_id, fn, img_bytes, mime)

    live_repo.verify_and_register_storage_object_sync(
        incident_id=inc_id,
        idempotency_key=idem,
        scope="incident_attachment",
        lease_owner=lease,
        object_path=obj_path,
        verified_sha256=sha,
        verified_mime=mime,
    )
    init_res = live_repo.initiate_storage_cleanup_sync(
        cleanup_id=clean_id,
        incident_id=inc_id,
        idempotency_key=idem,
        scope="incident_attachment",
        lease_owner=lease,
        object_paths=[obj_path],
        lease_sec=lease_sec,
    )
    observed_mono = time.monotonic()
    assert obj_path in init_res["delete_authorized_paths"]

    op_row = _query_cleanup_op_row(live_http_client, cloud_config, clean_id)
    assert op_row.get("created_at"), "Missing created_at on storage_cleanup_operations row"
    assert op_row.get("expires_at"), "Missing expires_at on storage_cleanup_operations row"
    timing = LeaseTimingRecord(
        cleanup_id=clean_id,
        created_at=op_row["created_at"],
        expires_at=op_row["expires_at"],
        observed_mono=observed_mono,
    )
    return inc_id, obj_path, idem, lease, clean_id, timing


def test_06_interrupted_upload_cleanup_and_expired_lease_recovery(
    cloud_config: DisposableCloudConfig,
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    live_repo: LiveCloudRpcClient,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
) -> None:
    """
    Verify immediate orphan cleanup after interrupted upload AND expired-lease
    recovery via both Admin HTTP endpoint and system-storage-recovery-worker.
    """
    # Subtest A: Immediate orphan cleanup after interrupted upload
    inc_a = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "orphan_imm")["id"]
    _, bytes_a, mime_a, ext_a, sha_a = make_unique_image("JPEG")
    fn_a = f"sha256_{sha_a}{ext_a}"
    path_a = f"{inc_a}/{fn_a}"

    idem_a = resource_ledger.make_idempotency_key("t06_imm")
    lease_a = resource_ledger.make_request_lease()
    fp_a = hashlib.sha256(f"{cloud_identities.citizen.user_id}:{inc_a}:{path_a}".encode()).hexdigest()
    resource_ledger.record_idempotency_key(idem_a)

    res_a = live_repo.reserve_photo_attachment_sync(
        idempotency_key=idem_a,
        scope="incident_attachment",
        actor_id=cloud_identities.citizen.user_id,
        incident_id=inc_a,
        request_fingerprint=fp_a,
        object_paths=[path_a],
        lease_owner=lease_a,
        lease_sec=15,
    )
    assert res_a["status"] == "RESERVED"

    # Pre-register path before issuing upload (SEC-AUD-04)
    resource_ledger.record_storage_object(path_a)
    live_repo.upload_incident_photo_sync(inc_a, fn_a, bytes_a, mime_a)

    live_repo.verify_and_register_storage_object_sync(
        incident_id=inc_a,
        idempotency_key=idem_a,
        scope="incident_attachment",
        lease_owner=lease_a,
        object_path=path_a,
        verified_sha256=sha_a,
        verified_mime=mime_a,
    )

    # Unfinalized REGISTERED object must NOT be retrievable
    assert (
        _authed_request(
            live_http_client,
            "GET",
            f"{live_api_base_url}/api/v1/incidents/{inc_a}/photos/{fn_a}",
            identity=cloud_identities.municipality,
        ).status_code
        == 404
    )

    clean_a = resource_ledger.make_cleanup_id("t06_imm")
    resource_ledger.record_cleanup_id(clean_a)
    init_a = live_repo.initiate_storage_cleanup_sync(
        cleanup_id=clean_a,
        incident_id=inc_a,
        idempotency_key=idem_a,
        scope="incident_attachment",
        lease_owner=lease_a,
        object_paths=[path_a],
        lease_sec=15,
    )
    assert path_a in init_a["delete_authorized_paths"]

    live_repo.delete_incident_photo(path_a, incident_id=inc_a)
    conf_a = live_repo.confirm_storage_cleanup_sync(
        cleanup_id=clean_a,
        incident_id=inc_a,
        idempotency_key=idem_a,
        scope="incident_attachment",
        lease_owner=lease_a,
        confirmed_paths=[path_a],
    )
    assert conf_a["status"] == "CLEANUP_CONFIRMED"
    assert conf_a["remaining_count"] == 0
    assert live_repo.download_incident_photo(path_a, incident_id=inc_a) is None
    assert _query_registry_row(live_http_client, cloud_config, path_a)["status"] == "DELETED"

    # Subtest B: Expired cleanup lease recovery (Admin HTTP + System Recovery Actor)
    rec_endpoint = f"{live_api_base_url}/api/v1/incidents/maintenance/recover-storage-cleanup"

    # 1. Initiate admin cleanup lease first and IMMEDIATELY verify pre-expiry rejection (SEC-AUD-07)
    adm_inc, adm_path, adm_idem, adm_lease, adm_clean, adm_timing = _setup_pending_cleanup_target(
        live_http_client,
        live_api_base_url,
        cloud_config,
        cloud_identities,
        live_repo,
        resource_ledger,
        make_unique_image,
        tag="adm_rec",
        lease_sec=15,
    )
    adm_payload = {
        "cleanup_id": adm_clean,
        "incident_id": adm_inc,
        "idempotency_key": adm_idem,
        "scope": "incident_attachment",
        "lease_sec": 30,
    }

    early_resp = _authed_request(
        live_http_client,
        "POST",
        rec_endpoint,
        identity=cloud_identities.admin_recovery,
        json=adm_payload,
    )
    assert early_resp.status_code == 503

    # 2. Non-admin roles must be denied HTTP 403
    assert (
        _authed_request(
            live_http_client,
            "POST",
            rec_endpoint,
            identity=cloud_identities.citizen,
            json=adm_payload,
        ).status_code
        == 403
    )
    assert (
        _authed_request(
            live_http_client,
            "POST",
            rec_endpoint,
            identity=cloud_identities.municipality,
            json=adm_payload,
        ).status_code
        == 403
    )

    # 3. Create second cleanup target for system-storage-recovery-worker
    sys_inc, sys_path, sys_idem, _, sys_clean, sys_timing = _setup_pending_cleanup_target(
        live_http_client,
        live_api_base_url,
        cloud_config,
        cloud_identities,
        live_repo,
        resource_ledger,
        make_unique_image,
        tag="sys_rec",
        lease_sec=15,
    )

    # 4. Wait dynamically until BOTH leases expire using server (expires_at - created_at) + monotonic elapsed time
    remaining_wait = compute_remaining_lease_wait_sec(
        [adm_timing, sys_timing],
        now_mono=time.monotonic(),
        buffer_sec=1.5,
    )
    if remaining_wait > 0:
        time.sleep(remaining_wait)

    # 5. Recover adm_inc via HTTP Admin maintenance endpoint
    rec_http_resp = _authed_request(
        live_http_client,
        "POST",
        rec_endpoint,
        identity=cloud_identities.admin_recovery,
        json=adm_payload,
    )
    assert rec_http_resp.status_code == 200, f"Admin recovery failed: HTTP {rec_http_resp.status_code}"
    rec_body = rec_http_resp.json()
    assert rec_body["status"] == "CLEANUP_RECOVERY_COMPLETED"
    assert rec_body["reconciled_count"] == 1
    assert live_repo.download_incident_photo(adm_path, incident_id=adm_inc) is None
    assert _query_registry_row(live_http_client, cloud_config, adm_path)["status"] == "DELETED"
    adm_op = _query_cleanup_op_row(live_http_client, cloud_config, adm_clean)
    assert adm_op["recovery_actor_id"] == cloud_identities.admin_recovery.user_id

    # 6. Recover sys_inc via direct trusted system worker using colon-free SYSTEM_RECOVERY_ACTOR_ID
    sys_rec = live_repo.execute_cleanup_recovery_workflow_sync(
        cleanup_id=sys_clean,
        incident_id=sys_inc,
        idempotency_key=sys_idem,
        scope="incident_attachment",
        recovery_actor_id=SYSTEM_RECOVERY_ACTOR_ID,
        recovery_actor_role="system",
        lease_sec=30,
    )
    assert sys_rec["status"] == "CLEANUP_RECOVERY_COMPLETED"
    assert sys_rec["reconciled_count"] == 1
    assert live_repo.download_incident_photo(sys_path, incident_id=sys_inc) is None
    assert _query_registry_row(live_http_client, cloud_config, sys_path)["status"] == "DELETED"
    sys_op = _query_cleanup_op_row(live_http_client, cloud_config, sys_clean)
    assert sys_op["recovery_actor_id"] == SYSTEM_RECOVERY_ACTOR_ID

    # 7. Stale original lease owner must be fenced out
    with pytest.raises(LiveCloudStorageError):
        live_repo.confirm_storage_cleanup_sync(
            cleanup_id=adm_clean,
            incident_id=adm_inc,
            idempotency_key=adm_idem,
            scope="incident_attachment",
            lease_owner=adm_lease,
            confirmed_paths=[adm_path],
        )


def test_07_audit_durability_and_access_control(
    cloud_config: DisposableCloudConfig,
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    resource_ledger: RunResourceLedger,
    make_unique_image: Any,
) -> None:
    """Verify durable incident_audits persistence across create/attach/verify/assign and 403 RBAC."""
    inc_id = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "audits")["id"]

    raw_bytes, _, _, expected_ext, expected_sha256 = make_unique_image("JPEG")
    expected_path = f"{inc_id}/sha256_{expected_sha256}{expected_ext}"
    idem_key = resource_ledger.make_idempotency_key("t07_aud")
    resource_ledger.record_idempotency_key(idem_key)

    # Pre-register storage object before upload (SEC-AUD-04)
    resource_ledger.record_storage_object(expected_path)

    up_resp = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("audit.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_key,
    )
    assert up_resp.status_code == 200

    assert (
        _authed_request(
            live_http_client,
            "POST",
            f"{live_api_base_url}/api/v1/incidents/{inc_id}/verify",
            identity=cloud_identities.municipality,
            json={"notes": "Audit durability check"},
        ).status_code
        == 200
    )
    assert (
        _authed_request(
            live_http_client,
            "POST",
            f"{live_api_base_url}/api/v1/incidents/{inc_id}/assign",
            identity=cloud_identities.municipality,
            json={"assigned_to": "TEAM-ALPHA", "assignment_type": "TEAM", "reason": "Audit check dispatch"},
        ).status_code
        == 200
    )

    audit_url = f"{live_api_base_url}/api/v1/incidents/{inc_id}/audit"
    assert _authed_request(live_http_client, "GET", audit_url, identity=cloud_identities.citizen).status_code == 403
    assert _authed_request(live_http_client, "GET", audit_url, identity=cloud_identities.assigned_worker).status_code == 403

    api_audits_resp = _authed_request(
        live_http_client, "GET", audit_url, identity=cloud_identities.municipality
    )
    assert api_audits_resp.status_code == 200
    api_audits = api_audits_resp.json()
    actions = [a["action"] for a in api_audits]
    assert actions == ["REPORTED", "ATTACH_PHOTOS", "VERIFIED", "ASSIGNED"]

    # Cross-check exact durable rows in PostgreSQL incident_audits table via PostgREST
    db_resp = _authed_request(
        live_http_client,
        "GET",
        f"{cloud_config.supabase_url}/rest/v1/incident_audits?incident_id=eq.{inc_id}&order=timestamp.asc,audit_id.asc&select=*",
        config_service=cloud_config,
    )
    assert db_resp.status_code == 200
    db_audits = db_resp.json()
    assert [row["audit_id"] for row in db_audits] == [row["audit_id"] for row in api_audits]
    assert [row["action"] for row in db_audits] == actions


def test_08_partial_config_and_storage_outage_fail_closed(
    cloud_identities: IdentityBundle,
    live_http_client: httpx.Client,
    live_api_base_url: str,
    resource_ledger: RunResourceLedger,
    spawn_isolated_backend: Any,
    make_unique_image: Any,
) -> None:
    """
    Verify D-02 fail-closed 503 behavior when:
    1. PostgREST URL + anon key are configured without SUPABASE_SERVICE_ROLE_KEY.
    2. Cloud persistence / Storage endpoint is unreachable (no local fallback).
    """
    inc_id = _create_live_incident(live_http_client, live_api_base_url, resource_ledger, "fail_closed")["id"]
    raw_bytes, _, _, expected_ext, expected_sha256 = make_unique_image("JPEG")
    filename = f"sha256_{expected_sha256}{expected_ext}"
    expected_path = f"{inc_id}/{filename}"

    # Pre-register storage object before upload (SEC-AUD-04)
    resource_ledger.record_storage_object(expected_path)

    idem_ok = resource_ledger.make_idempotency_key("t08_seed")
    resource_ledger.record_idempotency_key(idem_ok)
    seed_resp = _upload_photos_http(
        live_http_client,
        live_api_base_url,
        inc_id,
        [("files", ("seed.jpg", raw_bytes, "image/jpeg"))],
        identity=cloud_identities.citizen,
        idempotency_key=idem_ok,
    )
    assert seed_resp.status_code == 200

    # Case 1: Partial cloud config (missing service-role key) -> HTTP 503
    with spawn_isolated_backend({"SUPABASE_SERVICE_ROLE_KEY": ""}) as partial_url:
        post_partial = _upload_photos_http(
            live_http_client,
            partial_url,
            inc_id,
            [("files", ("fail.jpg", raw_bytes, "image/jpeg"))],
            identity=cloud_identities.citizen,
            idempotency_key=resource_ledger.make_idempotency_key("t08_part"),
        )
        assert post_partial.status_code == 503

        get_partial = _authed_request(
            live_http_client,
            "GET",
            f"{partial_url}/api/v1/incidents/{inc_id}/photos/{filename}",
            identity=cloud_identities.municipality,
        )
        assert get_partial.status_code == 503

    # Case 2: Unreachable cloud Storage / PostgREST endpoint -> HTTP 503 (no local fallback)
    closed_port = find_free_tcp_port()
    with spawn_isolated_backend(
        {
            "SUPABASE_URL": f"http://127.0.0.1:{closed_port}",
            "PERSISTENCE_TIMEOUT_SEC": "1.0",
        }
    ) as outage_url:
        post_outage = _upload_photos_http(
            live_http_client,
            outage_url,
            inc_id,
            [("files", ("outage.jpg", raw_bytes, "image/jpeg"))],
            idempotency_key=resource_ledger.make_idempotency_key("t08_out"),
        )
        assert post_outage.status_code == 503

        get_outage = live_http_client.get(
            f"{outage_url}/api/v1/incidents/{inc_id}/photos/{filename}",
        )
        assert get_outage.status_code == 503
