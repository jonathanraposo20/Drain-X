"""
Disposable Supabase Auth identity provisioning & real-JWT verification helpers.

Creates five run-scoped test identities against the approved disposable Supabase
project using the Admin Auth API, authenticates via `/auth/v1/token?grant_type=password`
to acquire genuine Supabase-issued access tokens (zero synthetic JWTs), and
cryptographically validates HS256 / ES256 signatures and `app_metadata` claims.
"""

from __future__ import annotations

import re
import secrets
from collections.abc import Mapping
from dataclasses import dataclass
from typing import Any, Optional, Tuple

import httpx
import jwt
from jwt.exceptions import PyJWTError

from live_cloud_tests.resource_ledger import RunResourceLedger
from live_cloud_tests.safety_gate import (
    SECRET_REGISTRY,
    SYSTEM_RECOVERY_ACTOR_ID,
    DisposableCloudConfig,
    RedactedHeaders,
    SecretString,
)

ALLOWED_ALGORITHMS = frozenset({"ES256", "HS256"})
ALLOWED_AUDIENCES = frozenset({"authenticated", "drainx"})
UUID_PATTERN = re.compile(
    r"^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\Z"
)


@dataclass(frozen=True)
class IdentitySpec:
    label: str
    role_slug: str
    app_metadata: dict[str, Any]
    expected_role: str
    expected_team: Optional[str]


REQUIRED_IDENTITIES: Tuple[IdentitySpec, ...] = (
    IdentitySpec(
        label="citizen",
        role_slug="citizen",
        app_metadata={"role": "citizen"},
        expected_role="citizen",
        expected_team=None,
    ),
    IdentitySpec(
        label="municipality",
        role_slug="municipality",
        app_metadata={"role": "municipality"},
        expected_role="municipality",
        expected_team=None,
    ),
    IdentitySpec(
        label="assigned_worker",
        role_slug="worker-alpha",
        app_metadata={"role": "worker", "team": "TEAM-ALPHA"},
        expected_role="worker",
        expected_team="TEAM-ALPHA",
    ),
    IdentitySpec(
        label="unassigned_worker",
        role_slug="worker-beta",
        app_metadata={"role": "worker", "team": "TEAM-BETA"},
        expected_role="worker",
        expected_team="TEAM-BETA",
    ),
    IdentitySpec(
        label="admin_recovery",
        role_slug="admin-rec",
        app_metadata={"role": "admin"},
        expected_role="admin",
        expected_team=None,
    ),
)


class IdentityProvisioningError(RuntimeError):
    """Raised when disposable Auth user creation, login, or JWT verification fails."""


@dataclass(frozen=True)
class ProvisionedIdentity:
    label: str
    user_id: str
    email: str
    app_metadata: dict[str, Any]
    access_token: SecretString
    jwt_alg: str
    jwt_kid: Optional[str]

    def __repr__(self) -> str:
        return (
            "ProvisionedIdentity("
            f"label={self.label!r}, "
            f"user_id={self.user_id!r}, "
            f"email={self.email!r}, "
            f"app_metadata={self.app_metadata!r}, "
            "access_token='<REDACTED_JWT>', "
            f"jwt_alg={self.jwt_alg!r}, "
            f"jwt_kid={self.jwt_kid!r})"
        )

    def __str__(self) -> str:
        return self.__repr__()

    def auth_headers(self, extra: Optional[Mapping[str, str]] = None) -> RedactedHeaders:
        __tracebackhide__ = True
        data: dict[str, str] = {"Authorization": f"Bearer {self.access_token.expose()}"}
        if extra:
            for k, v in extra.items():
                data[str(k)] = str(v)
        return RedactedHeaders(data)


@dataclass(frozen=True)
class IdentityBundle:
    citizen: ProvisionedIdentity
    municipality: ProvisionedIdentity
    assigned_worker: ProvisionedIdentity
    unassigned_worker: ProvisionedIdentity
    admin_recovery: ProvisionedIdentity


def inspect_and_validate_issued_jwt(
    access_token: str | SecretString,
    expected_user_id: str,
    expected_role: str,
    expected_team: Optional[str],
    config: DisposableCloudConfig,
    http_client: httpx.Client,
) -> Tuple[str, Optional[str]]:
    """
    Validate a genuine Supabase-issued JWT access token against cryptographic
    and claim invariants without exposing token characters or PyJWT frames in tracebacks.
    """
    __tracebackhide__ = True

    secret_token = (
        access_token
        if isinstance(access_token, SecretString)
        else SecretString(str(access_token))
    )
    if not secret_token.expose().strip():
        raise IdentityProvisioningError("Supabase Auth returned an empty access_token.")

    try:
        header = jwt.get_unverified_header(secret_token.expose())
    except PyJWTError as exc:
        raise IdentityProvisioningError(
            f"Failed to parse issued JWT header: {exc.__class__.__name__}"
        ) from None

    alg = header.get("alg")
    kid = header.get("kid")
    if alg not in ALLOWED_ALGORITHMS:
        raise IdentityProvisioningError(
            f"Issued token algorithm {alg!r} is unsupported. Expected ES256 or HS256."
        )

    payload: dict[str, Any]
    if alg == "HS256":
        if not config.supabase_jwt_secret or not config.supabase_jwt_secret.expose():
            raise IdentityProvisioningError(
                "Disposable Supabase project issued an HS256 token, but SUPABASE_JWT_SECRET "
                "is not configured. Export the disposable project's JWT secret before running tests."
            )
        try:
            payload = jwt.decode(
                secret_token.expose(),
                config.supabase_jwt_secret.expose(),
                algorithms=["HS256"],
                options={
                    "verify_signature": True,
                    "verify_exp": True,
                    "verify_aud": False,
                    "verify_iss": False,
                },
            )
        except PyJWTError as exc:
            raise IdentityProvisioningError(
                f"HS256 signature/expiry verification failed for disposable JWT: {exc.__class__.__name__}"
            ) from None
    else:
        if not kid or not isinstance(kid, str):
            raise IdentityProvisioningError("Issued ES256 JWT is missing required 'kid' header.")
        jwks_url = f"{config.supabase_url}/auth/v1/.well-known/jwks.json"
        jwks_resp = http_client.get(jwks_url)
        if jwks_resp.status_code != 200:
            raise IdentityProvisioningError(
                f"Failed to fetch Supabase JWKS from {jwks_url}: HTTP {jwks_resp.status_code}"
            )
        try:
            jwk_set = jwt.PyJWKSet.from_dict(jwks_resp.json())
            signing_key = jwk_set[kid].key
            payload = jwt.decode(
                secret_token.expose(),
                signing_key,
                algorithms=["ES256"],
                options={
                    "verify_signature": True,
                    "verify_exp": True,
                    "verify_aud": False,
                    "verify_iss": False,
                },
            )
        except KeyError:
            raise IdentityProvisioningError(
                f"JWKS endpoint did not contain signing key kid={kid!r}."
            ) from None
        except (PyJWTError, ValueError) as exc:
            raise IdentityProvisioningError(
                f"ES256 signature/expiry verification failed for disposable JWT: {exc.__class__.__name__}"
            ) from None

    expected_iss = f"{config.supabase_url}/auth/v1"
    if payload.get("iss") != expected_iss:
        raise IdentityProvisioningError(
            f"Issued token issuer mismatch: expected {expected_iss!r}, got {payload.get('iss')!r}."
        )
    if payload.get("sub") != expected_user_id:
        raise IdentityProvisioningError(
            f"Issued token subject mismatch: expected {expected_user_id!r}."
        )

    aud = payload.get("aud")
    if aud:
        aud_list = aud if isinstance(aud, list) else [aud]
        if not any(a in ALLOWED_AUDIENCES for a in aud_list):
            raise IdentityProvisioningError(f"Unexpected issued token audience: {aud!r}")

    app_meta = payload.get("app_metadata")
    if not isinstance(app_meta, dict):
        raise IdentityProvisioningError("Issued token missing expected app_metadata dict.")
    actual_role = app_meta.get("role")
    if actual_role != expected_role:
        raise IdentityProvisioningError(
            f"Issued token app_metadata.role mismatch: expected {expected_role!r}, got {actual_role!r}."
        )
    if expected_team is not None:
        actual_team = app_meta.get("team") or app_meta.get("assigned_team")
        if actual_team != expected_team:
            raise IdentityProvisioningError(
                f"Issued token app_metadata.team mismatch: expected {expected_team!r}, got {actual_team!r}."
            )

    return str(alg), (str(kid) if kid else None)


class DisposableIdentityProvisioner:
    """Provisions and cleans up run-scoped disposable users in Supabase Auth."""

    def __init__(
        self,
        config: DisposableCloudConfig,
        ledger: RunResourceLedger,
        http_client: httpx.Client,
    ) -> None:
        self._config = config
        self._ledger = ledger
        self._http = http_client

    def __repr__(self) -> str:
        return (
            "DisposableIdentityProvisioner("
            f"project_ref={self._config.project_ref!r}, "
            f"supabase_url={self._config.supabase_url!r})"
        )

    def __str__(self) -> str:
        return self.__repr__()

    def _service_headers(self) -> RedactedHeaders:
        __tracebackhide__ = True
        return RedactedHeaders(
            {
                "apikey": self._config.supabase_service_role_key.expose(),
                "Authorization": f"Bearer {self._config.supabase_service_role_key.expose()}",
                "Content-Type": "application/json",
            }
        )

    def _anon_headers(self) -> RedactedHeaders:
        __tracebackhide__ = True
        return RedactedHeaders(
            {
                "apikey": self._config.supabase_key.expose(),
                "Content-Type": "application/json",
            }
        )

    def _extract_access_token(self, login_resp: Any) -> SecretString:
        __tracebackhide__ = True
        body = login_resp.json()
        if isinstance(body, dict):
            if body.get("refresh_token"):
                SECRET_REGISTRY.register(str(body.get("refresh_token")))
            raw_access = str(body.get("access_token") or "")
        else:
            raw_access = ""
        return SecretString(raw_access)

    def provision_all(self) -> IdentityBundle:
        __tracebackhide__ = True
        provisioned: dict[str, ProvisionedIdentity] = {}
        admin_users_url = f"{self._config.supabase_url}/auth/v1/admin/users"
        token_url = f"{self._config.supabase_url}/auth/v1/token?grant_type=password"

        for spec in REQUIRED_IDENTITIES:
            email = self._ledger.make_test_email(spec.role_slug)
            temp_password = SecretString(secrets.token_urlsafe(24) + "!9Aa")

            create_resp = self._http.post(
                admin_users_url,
                headers=self._service_headers().to_raw_dict(),
                json={
                    "email": email,
                    "password": temp_password.expose(),
                    "email_confirm": True,
                    "app_metadata": dict(spec.app_metadata),
                    "user_metadata": {"test_harness": "drainx_live_cloud"},
                },
            )
            if create_resp.status_code not in (200, 201):
                raise IdentityProvisioningError(
                    f"Failed to create disposable Auth user '{spec.label}' ({email}): "
                    f"HTTP {create_resp.status_code}"
                )

            created_body = create_resp.json()
            user_obj = (
                created_body.get("user")
                if isinstance(created_body, dict) and "user" in created_body
                else created_body
            )
            user_id = str((user_obj or {}).get("id") or "")
            if not user_id:
                raise IdentityProvisioningError(
                    f"Supabase Admin API did not return a user id for '{spec.label}'."
                )
            self._ledger.record_auth_user(user_id)

            login_resp = self._http.post(
                token_url,
                headers=self._anon_headers().to_raw_dict(),
                json={"email": email, "password": temp_password.expose()},
            )
            if login_resp.status_code != 200:
                raise IdentityProvisioningError(
                    f"Failed to acquire real Supabase JWT for '{spec.label}' ({email}): "
                    f"HTTP {login_resp.status_code}"
                )

            secret_token = self._extract_access_token(login_resp)
            alg, kid = inspect_and_validate_issued_jwt(
                access_token=secret_token,
                expected_user_id=user_id,
                expected_role=spec.expected_role,
                expected_team=spec.expected_team,
                config=self._config,
                http_client=self._http,
            )

            provisioned[spec.label] = ProvisionedIdentity(
                label=spec.label,
                user_id=user_id,
                email=email,
                app_metadata=dict(spec.app_metadata),
                access_token=secret_token,
                jwt_alg=alg,
                jwt_kid=kid,
            )

        return IdentityBundle(
            citizen=provisioned["citizen"],
            municipality=provisioned["municipality"],
            assigned_worker=provisioned["assigned_worker"],
            unassigned_worker=provisioned["unassigned_worker"],
            admin_recovery=provisioned["admin_recovery"],
        )

    def cleanup_users(self) -> dict[str, Any]:
        """Delete only recorded, syntactically valid RFC 4122 Auth UUIDs."""
        __tracebackhide__ = True
        deleted: list[str] = []
        failed: list[dict[str, str]] = []
        skipped: list[str] = []
        headers = self._service_headers()

        for user_id in list(self._ledger.auth_user_ids):
            if not isinstance(user_id, str) or not UUID_PATTERN.match(user_id):
                skipped.append(user_id)
                continue

            url = f"{self._config.supabase_url}/auth/v1/admin/users/{user_id}"
            try:
                resp = self._http.delete(url, headers=headers.to_raw_dict())
                if resp.status_code in (200, 204, 404):
                    deleted.append(user_id)
                else:
                    failed.append({"user_id": user_id, "status": f"HTTP {resp.status_code}"})
            except httpx.RequestError as exc:
                failed.append({"user_id": user_id, "status": exc.__class__.__name__})

        return {"deleted": deleted, "failed": failed, "skipped": skipped}
