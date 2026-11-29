"""
Run-scoped resource ledger, non-destructive Storage cleanup, and lease timing
helpers for live cloud validation.

Tracks every disposable Auth user, incident, idempotency key, cleanup ID, and Storage
object created during a live run so cleanup targets only run-scoped artifacts and never
weakens database immutability triggers or touches unrelated records.
"""

from __future__ import annotations

import datetime
import re
import time
import uuid
from dataclasses import dataclass, field
from typing import Any, Optional, Sequence

import httpx

from live_cloud_tests.safety_gate import DisposableCloudConfig, RedactedHeaders

_CANONICAL_OBJECT_PATH_PATTERN = re.compile(
    r"^[A-Za-z0-9_-]{1,32}/sha256_[a-f0-9]{64}\.(jpg|png|webp)\Z"
)


def _append_unique(target: list[Any], item: Any) -> None:
    if item not in target:
        target.append(item)


@dataclass(frozen=True)
class LeaseTimingRecord:
    """Server-authoritative lease timestamps paired with local monotonic observation time."""

    cleanup_id: str
    created_at: str
    expires_at: str
    observed_mono: float


def _parse_iso_timestamptz(raw_ts: Any, field_name: str) -> datetime.datetime:
    if not isinstance(raw_ts, str) or not raw_ts.strip():
        raise ValueError(f"Missing or empty timestamp for {field_name}.")
    normalized = raw_ts.strip()
    if normalized.endswith("Z") or normalized.endswith("z"):
        normalized = normalized[:-1] + "+00:00"
    dt = datetime.datetime.fromisoformat(normalized)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=datetime.timezone.utc)
    return dt


def compute_remaining_lease_wait_sec(
    leases: Sequence[LeaseTimingRecord],
    now_mono: float,
    buffer_sec: float = 1.5,
) -> float:
    """
    Compute remaining wait time until all cleanup leases expire, using PostgreSQL's
    own `(expires_at - created_at)` duration anchored to local `time.monotonic()`
    so host-vs-database clock skew cannot cause premature recovery attempts.
    """
    if not leases:
        raise ValueError("At least one LeaseTimingRecord is required.")
    if buffer_sec < 0:
        raise ValueError("buffer_sec must be non-negative.")

    deadlines: list[float] = []
    for lease in leases:
        created_dt = _parse_iso_timestamptz(lease.created_at, f"{lease.cleanup_id}.created_at")
        expires_dt = _parse_iso_timestamptz(lease.expires_at, f"{lease.cleanup_id}.expires_at")
        lease_duration_sec = (expires_dt - created_dt).total_seconds()
        if lease_duration_sec <= 0:
            raise ValueError(
                f"Invalid lease duration ({lease_duration_sec}s) for {lease.cleanup_id}: "
                "expires_at must be strictly greater than created_at."
            )
        deadlines.append(lease.observed_mono + lease_duration_sec)

    max_deadline = max(deadlines)
    return max(0.0, (max_deadline - now_mono) + buffer_sec)


@dataclass
class RunResourceLedger:
    """Tracks run-scoped test identities, incidents, keys, and Storage objects."""

    run_id: str = field(default_factory=lambda: f"{int(time.time())}_{uuid.uuid4().hex[:8]}")
    auth_user_ids: list[str] = field(default_factory=list)
    incident_ids: list[str] = field(default_factory=list)
    idempotency_keys: list[tuple[str, str]] = field(default_factory=list)
    storage_object_paths: list[str] = field(default_factory=list)
    cleanup_ids: list[str] = field(default_factory=list)

    def __post_init__(self) -> None:
        clean = re.sub(r"[^A-Za-z0-9_-]", "", self.run_id)
        if not clean:
            clean = f"{int(time.time())}_{uuid.uuid4().hex[:8]}"
        self.run_id = clean[:24]

    def make_idempotency_key(self, label: str = "op") -> str:
        clean_label = re.sub(r"[^A-Za-z0-9_.-]", "_", label or "op") or "op"
        raw = f"cld_{self.run_id}_{clean_label}_{uuid.uuid4().hex[:8]}"
        key = raw[:64]
        if len(key) < 8:
            key = f"{key}_{uuid.uuid4().hex[:8]}"[:64]
        return key

    def make_cleanup_id(self, label: str = "op") -> str:
        clean_label = re.sub(r"[^A-Za-z0-9_-]", "_", label or "op") or "op"
        return f"clean_{self.run_id}_{clean_label}_{uuid.uuid4().hex[:8]}"[:64]

    def make_audit_id(self) -> str:
        return f"AUD-CLD-{uuid.uuid4().hex[:12].upper()}"

    def make_request_lease(self) -> str:
        return f"req_lease_{uuid.uuid4().hex}"

    def make_test_email(self, role_slug: str) -> str:
        clean_slug = re.sub(r"[^a-z0-9_-]", "-", role_slug.lower()).strip("-") or "user"
        return f"cld-{self.run_id.lower()}-{clean_slug}@example.test"

    def record_auth_user(self, user_id: str) -> None:
        if user_id:
            _append_unique(self.auth_user_ids, user_id)

    def record_incident(self, incident_id: str) -> None:
        if incident_id:
            _append_unique(self.incident_ids, incident_id)

    def record_idempotency_key(
        self, idempotency_key: str, scope: str = "incident_attachment"
    ) -> None:
        if idempotency_key:
            _append_unique(self.idempotency_keys, (idempotency_key, scope))

    def record_storage_object(self, object_path: str) -> None:
        if object_path:
            _append_unique(self.storage_object_paths, object_path)

    def record_cleanup_id(self, cleanup_id: str) -> None:
        if cleanup_id:
            _append_unique(self.cleanup_ids, cleanup_id)

    def summary_dict(self) -> dict[str, Any]:
        """Return a secret-free summary of resources created during this run."""
        return {
            "run_id": self.run_id,
            "auth_users_count": len(self.auth_user_ids),
            "auth_user_ids": list(self.auth_user_ids),
            "incidents_count": len(self.incident_ids),
            "incident_ids": list(self.incident_ids),
            "idempotency_keys_count": len(self.idempotency_keys),
            "storage_objects_count": len(self.storage_object_paths),
            "storage_object_paths": list(self.storage_object_paths),
            "cleanup_ids_count": len(self.cleanup_ids),
            "cleanup_ids": list(self.cleanup_ids),
            "db_teardown_note": (
                "Finalized incident, audit, and registry rows remain immutable by design "
                "(Migrations 004 & 005); delete the entire disposable Supabase project after validation."
            ),
        }

    def cleanup_storage_objects(
        self,
        config: DisposableCloudConfig,
        http_client: Optional[httpx.Client] = None,
    ) -> dict[str, Any]:
        """
        Remove ONLY canonical run-tracked Storage objects belonging to run-recorded incidents.

        Never issues wildcard deletes and never attempts to mutate or delete
        immutable PostgreSQL audit or registry records.
        """
        __tracebackhide__ = True
        deleted: list[str] = []
        failed: list[dict[str, str]] = []
        skipped: list[str] = []

        endpoint = f"{config.supabase_url}/storage/v1/object/{config.bucket_name}"
        headers = RedactedHeaders(
            {
                "apikey": config.supabase_service_role_key.expose(),
                "Authorization": f"Bearer {config.supabase_service_role_key.expose()}",
                "Content-Type": "application/json",
            }
        )

        def _run_delete(client: httpx.Client) -> None:
            __tracebackhide__ = True
            for obj_path in list(self.storage_object_paths):
                if not _CANONICAL_OBJECT_PATH_PATTERN.match(obj_path):
                    skipped.append(obj_path)
                    continue
                # Cross-check: Ensure the object path belongs to an incident tracked in this run
                prefix_inc = obj_path.split("/")[0]
                if prefix_inc not in self.incident_ids:
                    skipped.append(obj_path)
                    continue

                try:
                    resp = client.request(
                        "DELETE",
                        endpoint,
                        json={"prefixes": [obj_path]},
                        headers=headers.to_raw_dict(),
                    )
                    if resp.status_code in (200, 204, 404):
                        deleted.append(obj_path)
                    else:
                        failed.append({
                            "path": obj_path,
                            "status": f"HTTP {resp.status_code}",
                        })
                except httpx.RequestError as exc:
                    failed.append({
                        "path": obj_path,
                        "status": exc.__class__.__name__,
                    })

        if http_client is not None:
            _run_delete(http_client)
        else:
            with httpx.Client(
                timeout=config.persistence_timeout_sec,
                trust_env=False,
            ) as own_client:
                _run_delete(own_client)

        return {
            "deleted": deleted,
            "failed": failed,
            "skipped": skipped,
        }
