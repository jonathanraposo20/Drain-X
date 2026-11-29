"""
Isolated pytest configuration for opt-in live Supabase cloud validation.

Key isolation guarantees:
1. Lives under `backend/live_cloud_tests/` with its own `pytest.ini` so standard
   `pytest` invocations from `backend/` never collect this directory and
   `backend/tests/conftest.py`'s `autouse` fixture never disables persistence here.
2. Zero application imports (`app.*`) inside the pytest runner process; the test harness
   communicates with disposable Supabase and FastAPI exclusively via HTTP and PostgREST.
3. Managed FastAPI subprocesses always execute with `cwd=<tmp_dir>` and a minimal
   allowlisted environment (`RedactedEnv`) so `backend/.env` is never discovered or read.
4. `--live-dry-run` skips `live_cloud` tests cleanly without any network traffic.
5. Pytest traceback & captured-section scrubber removes all registered secrets, JWTs,
   Bearer tokens, and sensitive header/dict literals from failure output.
"""

from __future__ import annotations

import hashlib
import io
import json
import os
import random
import re
import socket
import subprocess
import sys
import time
from collections.abc import Mapping
from contextlib import contextmanager
from pathlib import Path
from typing import Any, Callable, Iterator, Optional, Tuple

import httpx
import pytest
from PIL import Image, ImageOps

from live_cloud_tests.auth_identities import (
    DisposableIdentityProvisioner,
    IdentityBundle,
)
from live_cloud_tests.resource_ledger import RunResourceLedger
from live_cloud_tests.rpc_client import LiveCloudRpcClient
from live_cloud_tests.safety_gate import (
    DisposableCloudConfig,
    RedactedEnv,
    SafetyGateError,
    scrub_sensitive_text,
    validate_safety_gate,
)

LIVE_TESTS_DIR = Path(__file__).resolve().parent
BACKEND_DIR = LIVE_TESTS_DIR.parent

_MINIMAL_OS_ENV_KEYS = (
    "PATH",
    "SYSTEMROOT",
    "WINDIR",
    "COMSPEC",
    "PATHEXT",
    "TEMP",
    "TMP",
    "USERPROFILE",
    "LOCALAPPDATA",
    "APPDATA",
    "SYSTEMDRIVE",
    "OS",
    "NUMBER_OF_PROCESSORS",
    "PROCESSOR_ARCHITECTURE",
    "HOME",
    "LANG",
    "LC_ALL",
)

_LOOPBACK_OUTAGE_URL_PATTERN = re.compile(r"^http://127\.0\.0\.1:([1-9][0-9]{0,4})\Z")


def scrub_sensitive_test_output(text: str) -> str:
    """Scrub all registered runtime secrets plus JWT/Bearer/header literals from output."""
    __tracebackhide__ = True
    return scrub_sensitive_text(text)


def pytest_addoption(parser: pytest.Parser) -> None:
    parser.addoption(
        "--live-dry-run",
        action="store_true",
        default=False,
        help="Validate harness structure, imports, and safety-gate unit tests without calling Supabase.",
    )


def pytest_collection_modifyitems(
    config: pytest.Config, items: list[pytest.Item]
) -> None:
    if config.getoption("--live-dry-run") or os.environ.get("LIVE_CLOUD_DRY_RUN") == "1":
        skip_marker = pytest.mark.skip(
            reason="DRY-RUN MODE: live_cloud test collected cleanly; zero network calls performed."
        )
        for item in items:
            if "live_cloud" in item.keywords:
                item.add_marker(skip_marker)


@pytest.hookimpl(hookwrapper=True)
def pytest_runtest_makereport(item: pytest.Item, call: pytest.CallInfo[Any]) -> Iterator[None]:
    """Scrub raw secrets from failed tracebacks AND all captured stdout/stderr/log sections."""
    outcome = yield
    rep = outcome.get_result()
    if rep.failed and rep.longrepr:
        rep.longrepr = scrub_sensitive_test_output(str(rep.longrepr))
    if getattr(rep, "sections", None):
        rep.sections = [
            (title, scrub_sensitive_test_output(content))
            for title, content in rep.sections
        ]


def find_free_tcp_port() -> int:
    """Bind an ephemeral loopback port cleanly and return its port number."""
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
        sock.bind(("127.0.0.1", 0))
        return int(sock.getsockname()[1])


_FORBIDDEN_OVERRIDE_ENV_KEYS = frozenset({
    "drainx_live_api_base_url",
    "http_proxy",
    "https_proxy",
    "all_proxy",
    "database_url",
})


def _validate_env_override_urls(
    overrides: Mapping[str, str],
    config: DisposableCloudConfig,
) -> None:
    __tracebackhide__ = True
    for raw_key, raw_val in overrides.items():
        key_lower = str(raw_key).strip().lower()
        val_str = str(raw_val)
        if key_lower in _FORBIDDEN_OVERRIDE_ENV_KEYS and val_str != "":
            raise SafetyGateError(
                f"{raw_key} override is forbidden in isolated backend subprocesses."
            )
        if key_lower == "supabase_url":
            if val_str == config.supabase_url:
                continue
            match = _LOOPBACK_OUTAGE_URL_PATTERN.match(val_str)
            if not match or not (1 <= int(match.group(1)) <= 65535):
                raise SafetyGateError(
                    "Isolated backend SUPABASE_URL override must match the validated disposable URL "
                    "or an explicit http://127.0.0.1:<port> loopback outage address."
                )


def build_isolated_backend_env(
    config: DisposableCloudConfig,
    audit_log_path: Path,
    backend_dir: Path = BACKEND_DIR,
    overrides: Optional[dict[str, str]] = None,
) -> RedactedEnv:
    """
    Construct an opaque sanitized subprocess environment (`RedactedEnv`) bound to `config`.

    Drops ambient `SUPABASE_*`, `DATABASE_URL`, `HTTP_PROXY`/`HTTPS_PROXY`, and `DRAINX_*`
    variables from the host shell so production settings cannot leak or redirect traffic.
    """
    __tracebackhide__ = True
    env_data: dict[str, str] = {}
    for key in _MINIMAL_OS_ENV_KEYS:
        if key in os.environ:
            env_data[key] = os.environ[key]

    env_data.update(
        {
            "PYTHONPATH": str(backend_dir),
            "PYTHONUNBUFFERED": "1",
            "ENVIRONMENT": "testing",
            "SYSTEM_MODE": "SIMULATION",
            "SUPABASE_URL": config.supabase_url,
            "SUPABASE_KEY": config.supabase_key.expose(),
            "SUPABASE_SERVICE_ROLE_KEY": config.supabase_service_role_key.expose(),
            "SUPABASE_JWT_SECRET": (
                config.supabase_jwt_secret.expose() if config.supabase_jwt_secret else ""
            ),
            "SUPABASE_AUTH_ENABLED": "True",
            "SUPABASE_STORAGE_BUCKET_INCIDENTS": config.bucket_name,
            "PERSISTENCE_TIMEOUT_SEC": str(config.persistence_timeout_sec),
            "DRAINX_AUDIT_LOG_PATH": str(audit_log_path),
            "DATABASE_URL": "",
        }
    )

    if overrides:
        _validate_env_override_urls(overrides, config)
        env_data.update(overrides)

    return RedactedEnv(env_data)


def _read_sanitized_stderr_tail(stderr_log_path: Path, max_chars: int = 400) -> str:
    """Read complete Uvicorn stderr log, scrub all registered secrets/patterns FIRST, then slice."""
    __tracebackhide__ = True
    try:
        full_content = stderr_log_path.read_text(encoding="utf-8", errors="replace")
    except Exception:
        return ""
    sanitized = scrub_sensitive_test_output(full_content)
    return sanitized[-max_chars:]


@contextmanager
def managed_uvicorn_server(
    env_dict: RedactedEnv | Mapping[str, str],
    work_dir: Path,
    port: int,
    startup_timeout_sec: float = 15.0,
) -> Iterator[str]:
    """
    Launch an isolated loopback Uvicorn FastAPI process in `work_dir` (never `backend/`)
    so `pydantic-settings` cannot accidentally load `backend/.env`.

    Uses `stdout=DEVNULL` and opens the stderr log file inside a `with` context manager
    spanning `subprocess.Popen` and teardown so OS handles never leak on `OSError`, then
    unlinks the temporary log file after process reaping and handle closure.
    """
    __tracebackhide__ = True
    safe_env = env_dict if isinstance(env_dict, RedactedEnv) else RedactedEnv(env_dict)
    work_dir.mkdir(parents=True, exist_ok=True)
    stderr_log_path = work_dir / "uvicorn_stderr.log"

    cmd = [
        sys.executable,
        "-m",
        "uvicorn",
        "app.main:app",
        "--host",
        "127.0.0.1",
        "--port",
        str(port),
        "--log-level",
        "warning",
    ]
    base_url = f"http://127.0.0.1:{port}"
    proc: Optional[subprocess.Popen[Any]] = None

    try:
        with open(stderr_log_path, "w", encoding="utf-8") as stderr_file:
            try:
                proc = subprocess.Popen(
                    cmd,
                    cwd=str(work_dir),
                    env=safe_env.to_raw_dict(),
                    stdin=subprocess.DEVNULL,
                    stdout=subprocess.DEVNULL,
                    stderr=stderr_file,
                )
                deadline = time.monotonic() + startup_timeout_sec
                last_err = ""
                with httpx.Client(timeout=2.0, trust_env=False) as probe_client:
                    while time.monotonic() < deadline:
                        if proc.poll() is not None:
                            stderr_file.flush()
                            safe_err_tail = _read_sanitized_stderr_tail(stderr_log_path)
                            raise RuntimeError(
                                f"Isolated uvicorn exited prematurely (rc={proc.returncode}): "
                                f"{safe_err_tail}"
                            )
                        try:
                            resp = probe_client.get(f"{base_url}/")
                            if resp.status_code == 200:
                                break
                            last_err = f"HTTP {resp.status_code}"
                        except httpx.RequestError as exc:
                            last_err = exc.__class__.__name__
                        time.sleep(0.25)
                    else:
                        stderr_file.flush()
                        safe_err_tail = _read_sanitized_stderr_tail(stderr_log_path)
                        raise RuntimeError(
                            f"Isolated uvicorn did not become healthy within {startup_timeout_sec}s "
                            f"at {base_url} (last error: {last_err}): "
                            f"{safe_err_tail}"
                        )
                yield base_url
            finally:
                if proc is not None and proc.poll() is None:
                    proc.terminate()
                    try:
                        proc.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        proc.kill()
                        proc.wait(timeout=5)
    finally:
        try:
            if stderr_log_path.exists():
                stderr_log_path.unlink()
        except OSError:
            pass


def _run_guarded_cleanup(fn: Callable[[], dict[str, Any]]) -> dict[str, Any]:
    __tracebackhide__ = True
    try:
        return fn()
    except Exception as exc:
        safe_msg = scrub_sensitive_test_output(f"{exc.__class__.__name__}: {exc}")
        return {"error": safe_msg}


def run_independent_session_teardown(
    storage_cleanup_fn: Callable[[], dict[str, Any]],
    auth_cleanup_fn: Callable[[], dict[str, Any]],
) -> Tuple[dict[str, Any], dict[str, Any]]:
    """Execute Storage cleanup and Auth user cleanup in independent guarded blocks."""
    __tracebackhide__ = True
    storage_res = _run_guarded_cleanup(storage_cleanup_fn)
    auth_res = _run_guarded_cleanup(auth_cleanup_fn)
    return storage_res, auth_res


@pytest.fixture(scope="session")
def cloud_config() -> DisposableCloudConfig:
    """Validate all fail-closed safety preconditions before any cloud network call."""
    return validate_safety_gate()


@pytest.fixture(scope="session")
def live_http_client(cloud_config: DisposableCloudConfig) -> Iterator[httpx.Client]:
    timeout = max(15.0, cloud_config.persistence_timeout_sec + 5.0)
    with httpx.Client(timeout=timeout, trust_env=False) as client:
        yield client


@pytest.fixture(scope="session")
def resource_ledger(
    cloud_config: DisposableCloudConfig,
    live_http_client: httpx.Client,
) -> Iterator[RunResourceLedger]:
    """
    Track run-scoped resources and guarantee Storage cleanup runs during session
    teardown regardless of whether `cloud_identities` was requested.
    """
    ledger = RunResourceLedger()
    try:
        yield ledger
    finally:
        storage_cleanup = _run_guarded_cleanup(
            lambda: ledger.cleanup_storage_objects(
                config=cloud_config,
                http_client=live_http_client,
            )
        )
        manifest = {
            "ledger": ledger.summary_dict(),
            "storage_cleanup": storage_cleanup,
        }
        print(
            "\n[LIVE CLOUD STORAGE LEDGER]",
            scrub_sensitive_test_output(json.dumps(manifest, indent=2)),
        )


@pytest.fixture(scope="session")
def live_repo(cloud_config: DisposableCloudConfig) -> LiveCloudRpcClient:
    """Return a standalone RPC & Storage client without importing any application modules."""
    return LiveCloudRpcClient(cloud_config)


@pytest.fixture(scope="session")
def live_api_base_url(
    cloud_config: DisposableCloudConfig,
    tmp_path_factory: pytest.TempPathFactory,
) -> Iterator[str]:
    """Launch loopback-only managed Uvicorn server in isolated temporary workspace."""
    work_dir = tmp_path_factory.mktemp("live_uvicorn_cwd")
    audit_path = work_dir / "live_cloud_test_audits.jsonl"
    port = find_free_tcp_port()
    env_dict = build_isolated_backend_env(cloud_config, audit_path, BACKEND_DIR)
    with managed_uvicorn_server(env_dict, work_dir, port) as base_url:
        yield base_url


@pytest.fixture(scope="session")
def cloud_identities(
    cloud_config: DisposableCloudConfig,
    resource_ledger: RunResourceLedger,
    live_http_client: httpx.Client,
) -> Iterator[IdentityBundle]:
    """
    Provision five disposable Auth identities with real Supabase JWTs and ensure
    tracked Auth users are deleted in an independently guarded teardown block.
    """
    provisioner = DisposableIdentityProvisioner(
        config=cloud_config,
        ledger=resource_ledger,
        http_client=live_http_client,
    )
    try:
        bundle = provisioner.provision_all()
        yield bundle
    finally:
        user_cleanup = _run_guarded_cleanup(provisioner.cleanup_users)
        auth_manifest = {
            "run_id": resource_ledger.run_id,
            "auth_user_ids": list(resource_ledger.auth_user_ids),
            "user_cleanup": user_cleanup,
        }
        print(
            "\n[LIVE CLOUD AUTH TEARDOWN]",
            scrub_sensitive_test_output(json.dumps(auth_manifest, indent=2)),
        )


@pytest.fixture
def spawn_isolated_backend(
    cloud_config: DisposableCloudConfig,
    tmp_path_factory: pytest.TempPathFactory,
) -> Callable[[Optional[dict[str, str]]], Any]:
    """Factory spawning a short-lived isolated loopback Uvicorn server with custom env overrides."""

    @contextmanager
    def _spawn(overrides: Optional[dict[str, str]] = None) -> Iterator[str]:
        work_dir = tmp_path_factory.mktemp("isolated_override_uvicorn")
        audit_path = work_dir / "override_audits.jsonl"
        port = find_free_tcp_port()
        env_dict = build_isolated_backend_env(
            config=cloud_config,
            audit_log_path=audit_path,
            backend_dir=BACKEND_DIR,
            overrides=overrides,
        )
        with managed_uvicorn_server(env_dict, work_dir, port) as base_url:
            yield base_url

    return _spawn


def _sanitize_image_bytes_pure_pil(raw_bytes: bytes) -> Tuple[bytes, str, str]:
    """
    Standalone pure-PIL replica of `app.services.media_sanitizer.sanitize_and_clean_image`
    without importing `app.*` into the pytest runner process.
    """
    src = Image.open(io.BytesIO(raw_bytes))
    src.load()
    detected_format = (src.format or "").upper()
    try:
        oriented = ImageOps.exif_transpose(src)
        if oriented is not None:
            src = oriented
    except Exception:
        pass

    target_mode = (
        "RGB"
        if detected_format == "JPEG"
        else ("RGBA" if src.mode in ("RGBA", "LA", "P") else "RGB")
    )
    clean_canvas = Image.new(target_mode, src.size)
    if target_mode == "RGB" and src.mode in ("RGBA", "LA", "P"):
        converted_src = src.convert("RGB")
        clean_canvas.paste(converted_src)
    else:
        clean_canvas.paste(src)

    out_buf = io.BytesIO()
    if detected_format == "JPEG":
        clean_canvas.save(out_buf, format="JPEG", quality=85, optimize=True)
        return out_buf.getvalue(), "image/jpeg", ".jpg"
    if detected_format == "PNG":
        clean_canvas.save(out_buf, format="PNG", optimize=True)
        return out_buf.getvalue(), "image/png", ".png"
    if detected_format == "WEBP":
        clean_canvas.save(out_buf, format="WEBP", quality=85)
        return out_buf.getvalue(), "image/webp", ".webp"
    raise ValueError(f"Unsupported image format: {detected_format!r}")


def generate_unique_test_image(
    img_format: str = "JPEG",
    rng: Optional[random.Random] = None,
) -> Tuple[bytes, bytes, str, str, str]:
    """
    Generate valid JPEG, PNG, or WebP bytes and compute exact post-sanitization
    bytes & SHA-256 by decoding `raw_bytes` through `_sanitize_image_bytes_pure_pil`.
    """
    generator = rng if rng is not None else random.Random()
    fmt_upper = img_format.upper()
    if fmt_upper == "JPG":
        fmt_upper = "JPEG"
    if fmt_upper not in ("JPEG", "PNG", "WEBP"):
        raise ValueError(f"Unsupported format: {fmt_upper}")

    width, height = 32, 32
    mode = "RGBA" if fmt_upper == "PNG" else "RGB"
    img = Image.new(mode, (width, height))
    pixels = []
    for _ in range(width * height):
        r = generator.randint(0, 255)
        g = generator.randint(0, 255)
        b = generator.randint(0, 255)
        pixels.append((r, g, b, 255) if mode == "RGBA" else (r, g, b))
    img.putdata(pixels)

    raw_buf = io.BytesIO()
    img.save(raw_buf, format=fmt_upper)
    raw_bytes = raw_buf.getvalue()

    sanitized_bytes, expected_mime, expected_ext = _sanitize_image_bytes_pure_pil(raw_bytes)
    expected_sha256 = hashlib.sha256(sanitized_bytes).hexdigest()
    return raw_bytes, sanitized_bytes, expected_mime, expected_ext, expected_sha256


@pytest.fixture(scope="session")
def make_unique_image() -> Callable[[str], Tuple[bytes, bytes, str, str, str]]:
    """Session fixture returning a unique JPEG/PNG/WebP image generator matching server sanitizer."""
    rng = random.Random()

    def _create(img_format: str = "JPEG") -> Tuple[bytes, bytes, str, str, str]:
        return generate_unique_test_image(img_format=img_format, rng=rng)

    return _create
