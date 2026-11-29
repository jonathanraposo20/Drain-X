"""
Standalone disposable Supabase RPC and Storage client for live cloud validation.

Exercises real PostgREST RPC functions and Supabase Storage endpoints using httpx
without importing any application modules (`app.*`) into the pytest runner process.
"""

from __future__ import annotations

import logging
import uuid
from typing import Any, List, Optional, Tuple

import httpx

from live_cloud_tests.safety_gate import (
    DisposableCloudConfig,
    RedactedHeaders,
    SecretString,
    scrub_sensitive_text,
)

logger = logging.getLogger("drainx.live_cloud.rpc")


class LiveCloudStorageError(RuntimeError):
    """Raised when disposable Supabase PostgREST RPC or Storage operation fails."""


def _safe_error_detail(resp: httpx.Response) -> str:
    """Return HTTP status and at most a scrubbed JSON error code; never echo raw response bodies."""
    __tracebackhide__ = True
    try:
        data = resp.json()
        if isinstance(data, dict) and data.get("code"):
            safe_code = scrub_sensitive_text(str(data["code"]))[:64]
            return f"HTTP {resp.status_code} (code={safe_code})"
    except Exception:
        pass
    return f"HTTP {resp.status_code}"


class LiveCloudRpcClient:
    """Direct, self-contained RPC & Storage client for disposable Supabase validation."""

    def __init__(self, config: DisposableCloudConfig) -> None:
        self._config = config
        self._supabase_url = config.supabase_url
        self._service_key: SecretString = config.supabase_service_role_key
        self._bucket = config.bucket_name
        self._timeout_sec = config.persistence_timeout_sec

    def __repr__(self) -> str:
        return (
            "LiveCloudRpcClient("
            f"supabase_url={self._supabase_url!r}, "
            f"bucket={self._bucket!r}, "
            "service_key='<REDACTED>')"
        )

    def __str__(self) -> str:
        return self.__repr__()

    def _service_headers(self, content_type: Optional[str] = None) -> RedactedHeaders:
        __tracebackhide__ = True
        raw_key = self._service_key.expose()
        headers: dict[str, str] = {
            "apikey": raw_key,
            "Authorization": f"Bearer {raw_key}",
        }
        if content_type:
            headers["Content-Type"] = content_type
        return RedactedHeaders(headers)

    def _call_rpc_sync(self, rpc_name: str, payload: dict[str, Any]) -> Any:
        __tracebackhide__ = True
        endpoint = f"{self._supabase_url}/rest/v1/rpc/{rpc_name}"
        headers = self._service_headers(content_type="application/json")
        try:
            with httpx.Client(timeout=self._timeout_sec, trust_env=False) as client:
                resp = client.post(endpoint, json=payload, headers=headers.to_raw_dict())
                if resp.status_code in (200, 201):
                    return resp.json()
                raise LiveCloudStorageError(
                    f"RPC {rpc_name} failed with {_safe_error_detail(resp)}"
                )
        except httpx.RequestError as exc:
            raise LiveCloudStorageError(
                f"RPC {rpc_name} network error: {exc.__class__.__name__}"
            ) from None

    def download_incident_photo(
        self,
        path: str,
        bucket: Optional[str] = None,
        incident_id: Optional[str] = None,
    ) -> Optional[Tuple[bytes, str]]:
        __tracebackhide__ = True
        target_bucket = bucket or self._bucket
        endpoint = f"{self._supabase_url}/storage/v1/object/authenticated/{target_bucket}/{path}"
        headers = self._service_headers()
        try:
            with httpx.Client(timeout=self._timeout_sec, trust_env=False) as client:
                resp = client.get(endpoint, headers=headers.to_raw_dict())
                if resp.status_code == 200:
                    content_type = resp.headers.get("content-type", "application/octet-stream")
                    return resp.content, content_type
                if resp.status_code == 404:
                    return None
                raise LiveCloudStorageError(
                    f"Storage download failed with {_safe_error_detail(resp)} for {path}"
                )
        except httpx.RequestError as exc:
            raise LiveCloudStorageError(
                f"Storage download network error for {path}: {exc.__class__.__name__}"
            ) from None

    def upload_incident_photo_sync(
        self,
        incident_id: str,
        photo_id: str,
        file_bytes: bytes,
        content_type: str,
        bucket: Optional[str] = None,
    ) -> str:
        __tracebackhide__ = True
        target_bucket = bucket or self._bucket
        object_path = f"{incident_id}/{photo_id}"
        endpoint = f"{self._supabase_url}/storage/v1/object/{target_bucket}/{object_path}"
        headers = self._service_headers(content_type=content_type).with_extra(
            {"x-upsert": "false"}
        )
        try:
            with httpx.Client(timeout=self._timeout_sec, trust_env=False) as client:
                resp = client.post(
                    endpoint,
                    content=file_bytes,
                    headers=headers.to_raw_dict(),
                )
                if resp.status_code in (200, 201):
                    return object_path
                raise LiveCloudStorageError(
                    f"Storage upload failed with {_safe_error_detail(resp)} for {object_path}"
                )
        except httpx.RequestError as exc:
            raise LiveCloudStorageError(
                f"Storage upload network error for {object_path}: {exc.__class__.__name__}"
            ) from None

    def delete_incident_photo(
        self,
        path: str,
        bucket: Optional[str] = None,
        incident_id: Optional[str] = None,
    ) -> bool:
        __tracebackhide__ = True
        target_bucket = bucket or self._bucket
        endpoint = f"{self._supabase_url}/storage/v1/object/{target_bucket}"
        headers = self._service_headers(content_type="application/json")
        try:
            with httpx.Client(timeout=self._timeout_sec, trust_env=False) as client:
                resp = client.request(
                    "DELETE",
                    endpoint,
                    json={"prefixes": [path]},
                    headers=headers.to_raw_dict(),
                )
                if resp.status_code in (200, 204, 404):
                    return True
                raise LiveCloudStorageError(
                    f"Storage delete failed with {_safe_error_detail(resp)} for {path}"
                )
        except httpx.RequestError as exc:
            raise LiveCloudStorageError(
                f"Storage delete network error for {path}: {exc.__class__.__name__}"
            ) from None

    def reserve_photo_attachment_sync(
        self,
        idempotency_key: str,
        scope: str,
        actor_id: str,
        incident_id: str,
        request_fingerprint: str,
        object_paths: List[str],
        lease_owner: str,
        lease_sec: int = 60,
    ) -> dict[str, Any]:
        payload = {
            "p_idempotency_key": idempotency_key,
            "p_scope": scope,
            "p_actor_id": actor_id,
            "p_incident_id": incident_id,
            "p_request_fingerprint": request_fingerprint,
            "p_object_paths": object_paths,
            "p_lease_owner": lease_owner,
            "p_lease_sec": lease_sec,
        }
        return self._call_rpc_sync("reserve_photo_attachment_rpc", payload)

    def verify_and_register_storage_object_sync(
        self,
        incident_id: str,
        idempotency_key: str,
        scope: str,
        lease_owner: str,
        object_path: str,
        verified_sha256: str,
        verified_mime: str,
    ) -> dict[str, Any]:
        payload = {
            "p_incident_id": incident_id,
            "p_idempotency_key": idempotency_key,
            "p_scope": scope,
            "p_lease_owner": lease_owner,
            "p_object_path": object_path,
            "p_verified_sha256": verified_sha256,
            "p_verified_mime": verified_mime,
        }
        return self._call_rpc_sync("verify_and_register_storage_object_rpc", payload)

    def initiate_storage_cleanup_sync(
        self,
        cleanup_id: str,
        incident_id: str,
        idempotency_key: str,
        scope: str,
        lease_owner: str,
        object_paths: List[str],
        lease_sec: int = 60,
    ) -> dict[str, Any]:
        payload = {
            "p_cleanup_id": cleanup_id,
            "p_incident_id": incident_id,
            "p_idempotency_key": idempotency_key,
            "p_scope": scope,
            "p_lease_owner": lease_owner,
            "p_object_paths": object_paths,
            "p_lease_sec": lease_sec,
        }
        return self._call_rpc_sync("initiate_storage_cleanup_rpc", payload)

    def confirm_storage_cleanup_sync(
        self,
        cleanup_id: str,
        incident_id: str,
        idempotency_key: str,
        scope: str,
        lease_owner: str,
        confirmed_paths: List[str],
    ) -> dict[str, Any]:
        payload = {
            "p_cleanup_id": cleanup_id,
            "p_incident_id": incident_id,
            "p_idempotency_key": idempotency_key,
            "p_scope": scope,
            "p_lease_owner": lease_owner,
            "p_confirmed_paths": confirmed_paths,
        }
        return self._call_rpc_sync("confirm_storage_cleanup_rpc", payload)

    def claim_expired_cleanup_operation_sync(
        self,
        cleanup_id: str,
        incident_id: str,
        idempotency_key: str,
        scope: str,
        recovery_actor_id: str,
        recovery_actor_role: str,
        recovery_lease_owner: str,
        lease_sec: int = 60,
    ) -> dict[str, Any]:
        payload = {
            "p_cleanup_id": cleanup_id,
            "p_incident_id": incident_id,
            "p_idempotency_key": idempotency_key,
            "p_scope": scope,
            "p_recovery_actor_id": recovery_actor_id,
            "p_recovery_actor_role": recovery_actor_role,
            "p_recovery_lease_owner": recovery_lease_owner,
            "p_lease_sec": lease_sec,
        }
        return self._call_rpc_sync("claim_expired_cleanup_operation_rpc", payload)

    def reconcile_storage_orphan_sync(
        self,
        cleanup_id: str,
        incident_id: str,
        idempotency_key: str,
        scope: str,
        object_path: str,
        recovery_actor_id: str,
        recovery_actor_role: str,
        recovery_lease_owner: str,
    ) -> dict[str, Any]:
        payload = {
            "p_cleanup_id": cleanup_id,
            "p_incident_id": incident_id,
            "p_idempotency_key": idempotency_key,
            "p_scope": scope,
            "p_object_path": object_path,
            "p_recovery_actor_id": recovery_actor_id,
            "p_recovery_actor_role": recovery_actor_role,
            "p_recovery_lease_owner": recovery_lease_owner,
        }
        return self._call_rpc_sync("reconcile_storage_orphan_rpc", payload)

    def record_storage_cleanup_uncertain_sync(
        self,
        cleanup_id: str,
        incident_id: str,
        idempotency_key: str,
        scope: str,
        lease_owner: str,
        uncertain_paths: List[str],
        error_detail: str,
    ) -> dict[str, Any]:
        payload = {
            "p_cleanup_id": cleanup_id,
            "p_incident_id": incident_id,
            "p_idempotency_key": idempotency_key,
            "p_scope": scope,
            "p_lease_owner": lease_owner,
            "p_uncertain_paths": uncertain_paths,
            "p_error_detail": error_detail,
        }
        return self._call_rpc_sync("record_storage_cleanup_uncertain_rpc", payload)

    def execute_cleanup_recovery_workflow_sync(
        self,
        cleanup_id: str,
        incident_id: str,
        idempotency_key: str,
        scope: str,
        recovery_actor_id: str,
        recovery_actor_role: str,
        lease_sec: Optional[int] = None,
    ) -> dict[str, Any]:
        __tracebackhide__ = True
        effective_lease_sec = lease_sec if lease_sec is not None else 60
        recovery_lease_owner = f"rec_lease_{uuid.uuid4().hex}"

        claim_res = self.claim_expired_cleanup_operation_sync(
            cleanup_id=cleanup_id,
            incident_id=incident_id,
            idempotency_key=idempotency_key,
            scope=scope,
            recovery_actor_id=recovery_actor_id,
            recovery_actor_role=recovery_actor_role,
            recovery_lease_owner=recovery_lease_owner,
            lease_sec=effective_lease_sec,
        )

        status = claim_res.get("status")
        if status == "CLEANUP_ALREADY_CONFIRMED":
            return claim_res

        if status != "CLEANUP_RECOVERY_CLAIMED":
            raise LiveCloudStorageError(
                f"Unexpected status from claim_expired_cleanup_operation: {status}"
            )

        remaining_paths = claim_res.get("remaining_paths", []) or []
        reconciled: list[dict[str, Any]] = []
        uncertain_paths: list[str] = []
        last_error = "Storage deletion failed during recovery"

        for p in remaining_paths:
            try:
                self.delete_incident_photo(p, incident_id=incident_id)
            except Exception as del_exc:
                uncertain_paths.append(p)
                last_error = scrub_sensitive_text(f"{del_exc.__class__.__name__}: {str(del_exc)}")
                continue

            rec_res = self.reconcile_storage_orphan_sync(
                cleanup_id=cleanup_id,
                incident_id=incident_id,
                idempotency_key=idempotency_key,
                scope=scope,
                object_path=p,
                recovery_actor_id=recovery_actor_id,
                recovery_actor_role=recovery_actor_role,
                recovery_lease_owner=recovery_lease_owner,
            )
            reconciled.append(rec_res)

        if uncertain_paths:
            self.record_storage_cleanup_uncertain_sync(
                cleanup_id=cleanup_id,
                incident_id=incident_id,
                idempotency_key=idempotency_key,
                scope=scope,
                lease_owner=recovery_lease_owner,
                uncertain_paths=uncertain_paths,
                error_detail=last_error,
            )

        final_status = (
            "CLEANUP_RECOVERY_PARTIAL_UNCERTAIN"
            if uncertain_paths
            else "CLEANUP_RECOVERY_COMPLETED"
        )
        return {
            "status": final_status,
            "cleanup_id": cleanup_id,
            "reconciled_count": len(reconciled),
            "reconciled_objects": reconciled,
            "uncertain_paths": uncertain_paths,
        }
