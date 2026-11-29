"""
Fail-closed safety gate and centralized secret redaction primitives for live Supabase validation.

Strictly reads only explicit process environment mappings (never `.env` files)
and aborts prior to any network traffic if project identity, keys, bucket, or
disposable confirmation invariants are violated.
"""

from __future__ import annotations

import math
import os
import re
import threading
import urllib.parse
from collections.abc import Iterator, Mapping
from dataclasses import dataclass
from typing import Optional

REQUIRED_RUN_FLAG = "1"
REQUIRED_BUCKET = "incident-evidence"
REQUIRED_BUCKET_MAX_SIZE_BYTES = 5 * 1024 * 1024  # 5 MB (matches config.py MAX_PHOTO_SIZE_BYTES)
REQUIRED_BUCKET_ALLOWED_MIME_TYPES = frozenset({"image/jpeg", "image/png", "image/webp"})
REQUIRED_DISPOSABLE_CONFIRMATION = "YES_DISPOSABLE_NO_PRODUCTION_DATA"

PROJECT_REF_PATTERN = re.compile(r"^[a-z0-9]{6,32}\Z")
# Colon-free server recovery actor identity matching ACTOR_ID_PATTERN and Migration 005 regex
SYSTEM_RECOVERY_ACTOR_ID = "system-storage-recovery-worker"

_SENSITIVE_HEADER_NAMES = frozenset({
    "authorization",
    "apikey",
    "x-device-key",
    "cookie",
    "set-cookie",
})

_EXACT_SENSITIVE_KEYS = frozenset({
    "authorization",
    "apikey",
    "x-device-key",
    "cookie",
    "set-cookie",
    "supabase_key",
    "supabase_service_role_key",
    "supabase_jwt_secret",
    "database_url",
    "password",
    "temp_password",
    "access_token",
    "refresh_token",
})

_NON_SECRET_KEYS = frozenset({
    "idempotency-key",
    "supabase_auth_enabled",
})

_JWT_PATTERN = re.compile(r"eyJ[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}\.[A-Za-z0-9_-]{4,}")
_BEARER_PATTERN = re.compile(r"Bearer\s+(?!<REDACTED)[A-Za-z0-9_.\-+/=]+", re.IGNORECASE)
_SENSITIVE_HEADER_PATTERN = re.compile(
    r"""(['"]?(?:authorization|apikey|x-device-key|cookie|set-cookie|refresh_token|access_token|[a-z0-9_]*password|supabase_key|supabase_service_role_key|supabase_jwt_secret|jwt_secret|service_key|anon_key)['"]?\s*[:=]\s*['"]?)(?!<REDACTED)([^'"\s,}\])]+)(['"]?)""",
    re.IGNORECASE,
)


def _is_sensitive_key(key: str) -> bool:
    clean = key.strip().lower()
    if clean in _EXACT_SENSITIVE_KEYS:
        return True
    if clean in _NON_SECRET_KEYS:
        return False
    return any(
        sub in clean
        for sub in ("secret", "token", "password", "cookie", "service_role", "apikey", "api_key", "jwt", "database_url")
    )


class SafetyGateError(RuntimeError):
    """Raised when any mandatory fail-closed precondition for cloud testing fails."""


class SecretRegistry:
    """
    Thread-safe registry of runtime secret literals (keys, passwords, JWTs, refresh tokens)
    used to guarantee exact literal + regex redaction across tracebacks, stdout/stderr, and logs.
    """

    def __init__(self) -> None:
        self._lock = threading.Lock()
        self._secrets: set[str] = set()

    def register(self, value: Optional[str | SecretString]) -> None:
        __tracebackhide__ = True
        if value is None:
            return
        raw = value._value if isinstance(value, SecretString) else str(value)
        if not raw or len(raw) < 6:
            return
        with self._lock:
            self._secrets.add(raw)
            if raw.lower().startswith("bearer "):
                token_part = raw[7:].strip()
                if len(token_part) >= 6:
                    self._secrets.add(token_part)
                    raw = token_part
            parts = raw.split(".")
            if len(parts) == 3 and parts[0].startswith("eyJ"):
                for seg in parts[1:]:
                    if len(seg) >= 8:
                        self._secrets.add(seg)

    def register_many(self, values: Mapping[str, Optional[str]] | list[Optional[str]]) -> None:
        __tracebackhide__ = True
        if isinstance(values, Mapping):
            for k, v in values.items():
                if _is_sensitive_key(k):
                    self.register(v)
        else:
            for v in values:
                self.register(v)

    def clear(self) -> None:
        with self._lock:
            self._secrets.clear()

    def scrub_text(self, text: str) -> str:
        __tracebackhide__ = True
        if not text:
            return text
        with self._lock:
            ordered = sorted(self._secrets, key=len, reverse=True)
        cleaned = text
        for secret in ordered:
            if secret in cleaned:
                cleaned = cleaned.replace(secret, "<REDACTED_SECRET>")
            escaped = repr(secret)[1:-1]
            if escaped and escaped != secret and len(escaped) >= 6 and escaped in cleaned:
                cleaned = cleaned.replace(escaped, "<REDACTED_SECRET>")
        cleaned = _JWT_PATTERN.sub("<REDACTED_JWT>", cleaned)
        cleaned = _BEARER_PATTERN.sub("Bearer <REDACTED_TOKEN>", cleaned)
        cleaned = _SENSITIVE_HEADER_PATTERN.sub(r"\1<REDACTED>\3", cleaned)
        return cleaned


SECRET_REGISTRY = SecretRegistry()


def scrub_sensitive_text(text: str) -> str:
    """Scrub all registered runtime secrets plus JWT/Bearer/header patterns from text."""
    __tracebackhide__ = True
    return SECRET_REGISTRY.scrub_text(text)


class SecretString:
    """
    Opaque string wrapper that hides raw secret characters in __repr__, __str__, and __format__.

    Automatically registers the raw value in `SECRET_REGISTRY` and allows access
    solely via `.expose()`.
    """

    __slots__ = ("_value",)

    def __init__(self, value: str, *, register: bool = True) -> None:
        __tracebackhide__ = True
        self._value = str(value)
        if register:
            SECRET_REGISTRY.register(self._value)

    def expose(self) -> str:
        __tracebackhide__ = True
        return self._value

    def __repr__(self) -> str:
        return "'<REDACTED>'"

    def __str__(self) -> str:
        return "<REDACTED>"

    def __format__(self, format_spec: str) -> str:
        return "<REDACTED>"

    def __len__(self) -> int:
        return len(self._value)

    def __bool__(self) -> bool:
        return bool(self._value)

    def __eq__(self, other: object) -> bool:
        if isinstance(other, SecretString):
            return self._value == other._value
        if isinstance(other, str):
            return self._value == other
        return False

    def __hash__(self) -> int:
        return hash(self._value)


class RedactedMapping(Mapping[str, str]):
    """
    Opaque mapping wrapper for HTTP headers and subprocess environment dicts.

    Automatically registers sensitive values in `SECRET_REGISTRY` and redacts all
    sensitive entries in `__repr__` and `__str__`.
    """

    def __init__(self, data: Optional[Mapping[str, str | SecretString]] = None) -> None:
        __tracebackhide__ = True
        self._data: dict[str, str] = {}
        if data:
            for k, v in data.items():
                raw_v = v.expose() if isinstance(v, SecretString) else str(v)
                self._data[str(k)] = raw_v
                if _is_sensitive_key(str(k)):
                    SECRET_REGISTRY.register(raw_v)

    def __getitem__(self, key: str) -> str:
        return self._data[key]

    def __iter__(self) -> Iterator[str]:
        return iter(self._data)

    def __len__(self) -> int:
        return len(self._data)

    def copy(self) -> RedactedMapping:
        return self.__class__(self._data)

    def with_extra(self, extra: Mapping[str, str | SecretString]) -> RedactedMapping:
        __tracebackhide__ = True
        merged: dict[str, str | SecretString] = dict(self._data)
        merged.update(extra)
        return self.__class__(merged)

    def to_raw_dict(self) -> dict[str, str]:
        __tracebackhide__ = True
        return dict(self._data)

    def __repr__(self) -> str:
        parts = []
        for k, v in self._data.items():
            shown = redact_secret(v) if _is_sensitive_key(k) else v
            parts.append(f"{k!r}: {shown!r}")
        return f"{self.__class__.__name__}({{{', '.join(parts)}}})"

    def __str__(self) -> str:
        return self.__repr__()


class RedactedHeaders(RedactedMapping):
    """Opaque mapping wrapper for HTTP request headers containing tokens or keys."""


class RedactedEnv(RedactedMapping):
    """Opaque mapping wrapper for sanitized isolated subprocess environments."""


def redact_secret(value: Optional[str | SecretString]) -> str:
    """Return a non-secret placeholder without exposing any token characters."""
    if value is None:
        return "<UNSET>"
    val_str = value.expose() if isinstance(value, SecretString) else str(value)
    if not val_str.strip():
        return "<UNSET>"
    return "<REDACTED>"


def sanitize_headers(headers: Mapping[str, str]) -> dict[str, str]:
    """Return a copy of HTTP headers with sensitive credentials redacted."""
    sanitized: dict[str, str] = {}
    for k, v in headers.items():
        if k.strip().lower() in _SENSITIVE_HEADER_NAMES or _is_sensitive_key(k):
            sanitized[k] = redact_secret(v)
        else:
            sanitized[k] = v
    return sanitized


def validate_exact_supabase_url(supabase_url: str, expected_ref: str) -> str:
    """
    Strictly validate that `supabase_url` resolves to exact hostname
    `https://<expected_ref>.supabase.co` with no userinfo, port, path, query, or fragment.
    Rejects loose substring spoofing, whitespace, control characters, empty `?`/`#`, and HTTP schemes.
    """
    if not isinstance(supabase_url, str) or not supabase_url:
        raise SafetyGateError("SUPABASE_URL must be a non-empty HTTPS Supabase project URL.")
    if any(ch.isspace() or ord(ch) < 32 or ord(ch) == 127 for ch in supabase_url):
        raise SafetyGateError(
            "SUPABASE_URL must not contain whitespace or ASCII control characters."
        )
    if "?" in supabase_url or "#" in supabase_url:
        raise SafetyGateError("SUPABASE_URL must not contain a query string or fragment.")
    if not isinstance(expected_ref, str) or not PROJECT_REF_PATTERN.match(expected_ref):
        raise SafetyGateError(
            "EXPECTED_DISPOSABLE_SUPABASE_REF must match ^[a-z0-9]{6,32}\\Z before URL validation."
        )

    parsed = urllib.parse.urlsplit(supabase_url)
    if parsed.scheme.lower() != "https":
        raise SafetyGateError("SUPABASE_URL must use the 'https' scheme.")
    if parsed.username is not None or parsed.password is not None:
        raise SafetyGateError("SUPABASE_URL must not contain URL userinfo credentials.")
    try:
        port = parsed.port
    except ValueError as exc:
        raise SafetyGateError("SUPABASE_URL contains an invalid port specification.") from exc
    if port is not None:
        raise SafetyGateError("SUPABASE_URL must not specify an explicit port.")

    expected_host = f"{expected_ref}.supabase.co"
    if parsed.netloc.lower() != expected_host:
        raise SafetyGateError(
            f"SUPABASE_URL netloc '{parsed.netloc}' does not exactly match "
            f"expected disposable host '{expected_host}'."
        )

    actual_host = (parsed.hostname or "").lower()
    if actual_host != expected_host:
        raise SafetyGateError(
            f"SUPABASE_URL hostname '{actual_host or '<EMPTY>'}' does not exactly match "
            f"expected disposable host '{expected_host}'."
        )

    if parsed.path not in ("", "/"):
        raise SafetyGateError("SUPABASE_URL must not include a URL path suffix.")
    if parsed.query or parsed.fragment:
        raise SafetyGateError("SUPABASE_URL must not contain a query string or fragment.")

    return f"https://{expected_host}"


@dataclass(frozen=True)
class DisposableCloudConfig:
    """Validated disposable Supabase cloud test configuration with SecretString credentials."""

    project_ref: str
    supabase_url: str
    supabase_key: SecretString
    supabase_service_role_key: SecretString
    supabase_jwt_secret: Optional[SecretString]
    bucket_name: str
    auth_enabled: bool
    persistence_timeout_sec: float

    def __repr__(self) -> str:
        return (
            "DisposableCloudConfig("
            f"project_ref={self.project_ref!r}, "
            f"supabase_url={self.supabase_url!r}, "
            f"supabase_key={redact_secret(self.supabase_key)!r}, "
            f"supabase_service_role_key={redact_secret(self.supabase_service_role_key)!r}, "
            f"supabase_jwt_secret={redact_secret(self.supabase_jwt_secret)!r}, "
            f"bucket_name={self.bucket_name!r}, "
            f"auth_enabled={self.auth_enabled!r}, "
            f"persistence_timeout_sec={self.persistence_timeout_sec!r})"
        )

    def __str__(self) -> str:
        return self.__repr__()


def _validate_api_key_format(
    var_name: str,
    raw_value: Optional[str],
    errors: list[str],
) -> Optional[SecretString]:
    __tracebackhide__ = True
    if raw_value is None or not raw_value:
        errors.append(f"{var_name} must be explicitly set.")
        return None
    SECRET_REGISTRY.register(raw_value)
    if raw_value != raw_value.strip() or any(ch.isspace() for ch in raw_value):
        errors.append(f"{var_name} must not contain whitespace.")
        return None
    if len(raw_value) < 20:
        errors.append(f"{var_name} length must be at least 20 characters.")
        return None
    return SecretString(raw_value)


def validate_safety_gate(env: Optional[Mapping[str, str]] = None) -> DisposableCloudConfig:
    """
    Validate all fail-closed preconditions for live Supabase testing.

    Reads strictly from `env` (or `os.environ` when omitted) and never inspects
    `backend/.env` or logs raw credential values.
    """
    __tracebackhide__ = True
    source_env = os.environ if env is None else env
    for secret_env_key in (
        "SUPABASE_KEY",
        "SUPABASE_SERVICE_ROLE_KEY",
        "SUPABASE_JWT_SECRET",
        "DATABASE_URL",
    ):
        if secret_env_key in source_env:
            SECRET_REGISTRY.register(source_env.get(secret_env_key))

    errors: list[str] = []

    # Disallow external API bypass whenever present and non-empty (including whitespace-only)
    raw_api_url = source_env.get("DRAINX_LIVE_API_BASE_URL")
    if raw_api_url is not None and raw_api_url != "":
        errors.append(
            "DRAINX_LIVE_API_BASE_URL is forbidden; all live tests must run against an "
            "isolated loopback managed Uvicorn server."
        )

    run_flag = source_env.get("RUN_LIVE_SUPABASE_TESTS", "")
    if run_flag != REQUIRED_RUN_FLAG:
        errors.append(
            f"RUN_LIVE_SUPABASE_TESTS must equal {REQUIRED_RUN_FLAG!r} for live cloud execution."
        )

    env_mode = source_env.get("ENVIRONMENT", "").strip()
    if env_mode.lower() == "production":
        errors.append("ENVIRONMENT must not be 'production' for disposable cloud tests.")

    disposable_confirm = source_env.get("CONFIRM_DISPOSABLE_SUPABASE_PROJECT", "")
    if disposable_confirm != REQUIRED_DISPOSABLE_CONFIRMATION:
        errors.append(
            "CONFIRM_DISPOSABLE_SUPABASE_PROJECT must exactly equal "
            f"{REQUIRED_DISPOSABLE_CONFIRMATION!r}."
        )

    expected_ref = source_env.get("EXPECTED_DISPOSABLE_SUPABASE_REF", "")
    ref_valid = bool(PROJECT_REF_PATTERN.match(expected_ref))
    if not ref_valid:
        errors.append(
            "EXPECTED_DISPOSABLE_SUPABASE_REF must be set and match ^[a-z0-9]{6,32}\\Z."
        )

    forbidden_raw = source_env.get("FORBIDDEN_SUPABASE_REFS", "")
    if forbidden_raw and ref_valid:
        forbidden_refs = {item.strip().lower() for item in forbidden_raw.split(",") if item.strip()}
        if expected_ref.lower() in forbidden_refs:
            errors.append(
                f"EXPECTED_DISPOSABLE_SUPABASE_REF ({expected_ref}) is listed in FORBIDDEN_SUPABASE_REFS."
            )

    raw_url = source_env.get("SUPABASE_URL", "")
    normalized_url = ""
    if ref_valid:
        try:
            normalized_url = validate_exact_supabase_url(raw_url, expected_ref)
        except SafetyGateError as url_exc:
            errors.append(str(url_exc))
    else:
        if not raw_url.strip():
            errors.append("SUPABASE_URL must be explicitly set.")

    anon_key = _validate_api_key_format("SUPABASE_KEY", source_env.get("SUPABASE_KEY"), errors)
    service_key = _validate_api_key_format(
        "SUPABASE_SERVICE_ROLE_KEY",
        source_env.get("SUPABASE_SERVICE_ROLE_KEY"),
        errors,
    )
    if anon_key is not None and service_key is not None and anon_key == service_key:
        errors.append("SUPABASE_SERVICE_ROLE_KEY must be distinct from SUPABASE_KEY.")

    auth_enabled_raw = source_env.get("SUPABASE_AUTH_ENABLED", "")
    if auth_enabled_raw not in ("True", "true"):
        errors.append("SUPABASE_AUTH_ENABLED must be explicitly set to 'True'.")

    bucket_name = source_env.get("SUPABASE_STORAGE_BUCKET_INCIDENTS", "")
    if bucket_name != REQUIRED_BUCKET:
        errors.append(
            f"SUPABASE_STORAGE_BUCKET_INCIDENTS must equal {REQUIRED_BUCKET!r}."
        )

    timeout_raw = source_env.get("PERSISTENCE_TIMEOUT_SEC", "").strip() or "10.0"
    timeout_val = 10.0
    try:
        timeout_val = float(timeout_raw)
        if not math.isfinite(timeout_val) or not (0.5 <= timeout_val <= 20.0):
            errors.append("PERSISTENCE_TIMEOUT_SEC must be a finite number between 0.5 and 20.0.")
    except ValueError:
        errors.append("PERSISTENCE_TIMEOUT_SEC must be a valid numeric value.")

    jwt_secret_raw = source_env.get("SUPABASE_JWT_SECRET")
    jwt_secret: Optional[SecretString] = None
    if jwt_secret_raw is not None and jwt_secret_raw != "":
        SECRET_REGISTRY.register(jwt_secret_raw)
        if jwt_secret_raw != jwt_secret_raw.strip():
            errors.append("SUPABASE_JWT_SECRET must not contain leading or trailing whitespace.")
        elif len(jwt_secret_raw) < 16:
            errors.append("SUPABASE_JWT_SECRET must be at least 16 characters when provided.")
        else:
            jwt_secret = SecretString(jwt_secret_raw)

    if errors or anon_key is None or service_key is None:
        bullet_list = "\n - ".join(errors)
        raise SafetyGateError(
            "FAIL-CLOSED LIVE SUPABASE SAFETY GATE ABORT:\n"
            f" - {bullet_list}"
        )

    return DisposableCloudConfig(
        project_ref=expected_ref,
        supabase_url=normalized_url,
        supabase_key=anon_key,
        supabase_service_role_key=service_key,
        supabase_jwt_secret=jwt_secret,
        bucket_name=bucket_name,
        auth_enabled=True,
        persistence_timeout_sec=timeout_val,
    )
