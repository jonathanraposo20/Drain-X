"""
100% offline unit tests verifying the safety gate, secret redaction,
Pytest output scrubbing, image sanitizer parity, teardown reliability,
lease timing math, and isolated subprocess env invariants.

Zero network calls. Never touches Supabase or reads `backend/.env`.
"""

from __future__ import annotations

import ast
import base64
import builtins
import hashlib
import json
import os
import re
import subprocess
import sys
import textwrap
from email.parser import BytesParser
from pathlib import Path
from typing import Any

import httpx
import pytest

from live_cloud_tests.auth_identities import (
    REQUIRED_IDENTITIES,
    UUID_PATTERN,
    DisposableIdentityProvisioner,
    IdentityBundle,
    ProvisionedIdentity,
)
from live_cloud_tests.conftest import (
    BACKEND_DIR,
    _sanitize_image_bytes_pure_pil,
    build_isolated_backend_env,
    generate_unique_test_image,
    managed_uvicorn_server,
    run_independent_session_teardown,
    scrub_sensitive_test_output,
)
from live_cloud_tests.resource_ledger import (
    _CANONICAL_OBJECT_PATH_PATTERN,
    LeaseTimingRecord,
    RunResourceLedger,
    compute_remaining_lease_wait_sec,
)
from live_cloud_tests.rpc_client import LiveCloudRpcClient
from live_cloud_tests.safety_gate import (
    PROJECT_REF_PATTERN,
    REQUIRED_BUCKET,
    REQUIRED_BUCKET_MAX_SIZE_BYTES,
    REQUIRED_DISPOSABLE_CONFIRMATION,
    SECRET_REGISTRY,
    SYSTEM_RECOVERY_ACTOR_ID,
    DisposableCloudConfig,
    RedactedEnv,
    RedactedHeaders,
    SafetyGateError,
    SecretString,
    redact_secret,
    sanitize_headers,
    validate_exact_supabase_url,
    validate_safety_gate,
)
from live_cloud_tests import test_supabase_live_cloud_validation as live_validation

pytestmark = pytest.mark.harness_unit

_VALID_REF = "disposable1234567890"
_VALID_URL = f"https://{_VALID_REF}.supabase.co"
_DUMMY_ANON_KEY = "dummy-anon-placeholder-0000000001"
_DUMMY_SVC_KEY = "dummy-service-role-placeholder-0002"
_DUMMY_JWT_SECRET = "dummy-hs256-jwt-secret-placeholder-12345"


def _make_valid_env(**overrides: str) -> dict[str, str]:
    base = {
        "RUN_LIVE_SUPABASE_TESTS": "1",
        "ENVIRONMENT": "testing",
        "CONFIRM_DISPOSABLE_SUPABASE_PROJECT": REQUIRED_DISPOSABLE_CONFIRMATION,
        "EXPECTED_DISPOSABLE_SUPABASE_REF": _VALID_REF,
        "SUPABASE_URL": _VALID_URL,
        "SUPABASE_KEY": _DUMMY_ANON_KEY,
        "SUPABASE_SERVICE_ROLE_KEY": _DUMMY_SVC_KEY,
        "SUPABASE_AUTH_ENABLED": "True",
        "SUPABASE_STORAGE_BUCKET_INCIDENTS": REQUIRED_BUCKET,
        "PERSISTENCE_TIMEOUT_SEC": "10.0",
        "SUPABASE_JWT_SECRET": _DUMMY_JWT_SECRET,
    }
    base.update(overrides)
    return base


def _extract_persistence_repo_regexes() -> dict[str, re.Pattern[str]]:
    """Parse exact regex patterns from `persistence_repository.py` AST without executing module imports."""
    repo_file = BACKEND_DIR / "app" / "services" / "persistence_repository.py"
    tree = ast.parse(repo_file.read_text(encoding="utf-8-sig"))
    target_names = {
        "ACTOR_ID_PATTERN",
        "IDEMPOTENCY_KEY_PATTERN",
        "CLEANUP_ID_PATTERN",
        "AUDIT_ID_PATTERN",
        "REQUEST_LEASE_PATTERN",
    }
    extracted: dict[str, re.Pattern[str]] = {}
    for node in tree.body:
        name = None
        value = None
        if isinstance(node, ast.Assign) and len(node.targets) == 1 and isinstance(node.targets[0], ast.Name):
            name = node.targets[0].id
            value = node.value
        elif isinstance(node, ast.AnnAssign) and isinstance(node.target, ast.Name):
            name = node.target.id
            value = node.value
        if name in target_names and isinstance(value, ast.Call):
            if value.args and isinstance(value.args[0], ast.Constant) and isinstance(value.args[0].value, str):
                extracted[name] = re.compile(value.args[0].value)
    assert set(extracted.keys()) == target_names
    return extracted


# ---------------------------------------------------------------------------
# SEC-AUD-01: Zero Application Imports & Image Sanitizer Byte-for-Byte Parity
# ---------------------------------------------------------------------------


def test_zero_application_modules_loaded_in_runner_process() -> None:
    """Verify that importing live_cloud_tests and generating images never loads app.*."""
    generate_unique_test_image("JPEG")
    generate_unique_test_image("PNG")
    generate_unique_test_image("WEBP")

    loaded_app = {m for m in sys.modules if m == "app" or m.startswith("app.")}
    assert not loaded_app, (
        f"CRITICAL: Application modules {loaded_app} loaded into test runner sys.modules! "
        "Must remain 100% decoupled from app.* to prevent reading backend/.env."
    )
    assert "dotenv" not in sys.modules and "pydantic_settings" not in sys.modules


@pytest.mark.parametrize("img_format", ["PNG", "JPEG", "WEBP"])
def test_generate_unique_image_matches_production_sanitizer_byte_for_byte(
    img_format: str,
) -> None:
    """
    Prove that PNG, JPEG, and WebP images produced by `generate_unique_test_image`
    match `backend/app/services/media_sanitizer.py` byte-for-byte and SHA-256-for-SHA-256,
    while keeping `app.*` completely out of the pytest runner process.
    """
    raw_bytes, san_bytes, exp_mime, exp_ext, exp_sha256 = generate_unique_test_image(img_format)
    assert "app" not in sys.modules

    child_script = textwrap.dedent(
        """
        import base64, hashlib, importlib.util, json, sys
        from pathlib import Path
        payload = json.loads(sys.stdin.read())
        raw_bytes = base64.b64decode(payload["raw_b64"])
        ms_path = Path(payload["media_sanitizer_path"])
        spec = importlib.util.spec_from_file_location("_standalone_media_sanitizer", ms_path)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        san, mime, ext = mod.sanitize_and_clean_image(raw_bytes, payload["claim_mime"])
        print(json.dumps({
            "san_b64": base64.b64encode(san).decode("ascii"),
            "sha256": hashlib.sha256(san).hexdigest(),
            "mime": mime,
            "ext": ext,
        }))
        """
    )
    ms_path = BACKEND_DIR / "app" / "services" / "media_sanitizer.py"
    stdin_data = json.dumps(
        {
            "raw_b64": base64.b64encode(raw_bytes).decode("ascii"),
            "claim_mime": exp_mime,
            "media_sanitizer_path": str(ms_path),
        }
    )
    proc = subprocess.run(
        [sys.executable, "-c", child_script],
        input=stdin_data,
        capture_output=True,
        text=True,
        check=True,
    )
    prod = json.loads(proc.stdout)
    prod_bytes = base64.b64decode(prod["san_b64"])

    assert san_bytes == prod_bytes, f"{img_format} sanitized bytes differ from media_sanitizer.py"
    assert exp_sha256 == prod["sha256"], f"{img_format} SHA-256 differs from media_sanitizer.py"
    assert exp_mime == prod["mime"]
    assert exp_ext == prod["ext"]

    # Determinism check with fixed RNG seed
    import random

    out1 = generate_unique_test_image(img_format, rng=random.Random(12345))
    out2 = generate_unique_test_image(img_format, rng=random.Random(12345))
    assert out1 == out2


# ---------------------------------------------------------------------------
# SEC-AUD-02: Centralized SecretRegistry, Opaque Wrappers & Real Pytest Subprocess Reproduction
# ---------------------------------------------------------------------------


def test_secret_string_and_opaque_mapping_redaction() -> None:
    raw = "eyJhbGciOiJIUzI1NiJ9.rawpayload123.secret12345"
    sec = SecretString(raw)

    assert repr(sec) == "'<REDACTED>'"
    assert str(sec) == "<REDACTED>"
    assert f"{sec}" == "<REDACTED>"
    assert raw not in repr(sec)
    assert raw not in str(sec)
    assert raw not in f"{sec}"
    assert sec.expose() == raw
    assert len(sec) == len(raw)
    assert sec == raw

    hdrs = RedactedHeaders(
        {
            "Authorization": f"Bearer {raw}",
            "apikey": "sb_secret_opaque_key_123456",
            "Idempotency-Key": "cld_test_key_001",
            "Content-Type": "application/json",
        }
    )
    rendered_hdrs = repr(hdrs)
    assert "rawpayload123" not in rendered_hdrs
    assert "sb_secret_opaque_key_123456" not in rendered_hdrs
    assert "cld_test_key_001" in rendered_hdrs
    assert hdrs["apikey"] == "sb_secret_opaque_key_123456"

    cfg = validate_safety_gate(_make_valid_env())
    assert isinstance(cfg.supabase_key, SecretString)
    assert isinstance(cfg.supabase_service_role_key, SecretString)
    assert isinstance(cfg.supabase_jwt_secret, SecretString)

    rpc_client = LiveCloudRpcClient(cfg)
    assert _DUMMY_SVC_KEY not in repr(rpc_client)
    assert "<REDACTED>" in repr(rpc_client)


def test_scrub_sensitive_test_output_removes_tokens_dicts_and_registered_literals() -> None:
    jwt_sample = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.doNotLeakThisSignature123"
    bearer_sample = "Bearer some-super-secret-token-value-99"
    opaque_key = "sb_secret_dict_literal_9988776655"
    SECRET_REGISTRY.register(opaque_key)

    raw_text = (
        f"AssertionError: headers={{'apikey': '{opaque_key}', 'Authorization': '{bearer_sample}'}}\n"
        f"Response body contains token {jwt_sample}"
    )
    clean_text = scrub_sensitive_test_output(raw_text)

    assert jwt_sample not in clean_text
    assert "doNotLeakThisSignature123" not in clean_text
    assert "some-super-secret-token-value-99" not in clean_text
    assert opaque_key not in clean_text


@pytest.mark.parametrize(
    "pytest_flags",
    [
        [],
        ["-vv"],
        ["--showlocals"],
        ["-vv", "--showlocals"],
    ],
)
def test_real_pytest_subprocess_zero_secret_leakage_across_all_modes(
    tmp_path: Path,
    pytest_flags: list[str],
) -> None:
    """
    Reproduce failures across all 6 secret classes inside an isolated real `pytest`
    subprocess loaded with `live_cloud_tests.conftest` and prove ZERO occurrences
    of any sentinel secret appear in rendered stdout+stderr across default traceback,
    `-vv`, `--showlocals`, and `-vv --showlocals`.
    """
    sentinels = {
        "ANON_KEY": "sb_publishable_SNTL_ANON_K99112233",
        "SVC_KEY": "sb_secret_SNTL_SVC_K88776655",
        "JWT_SECRET": "SNTL_HS256_MASTER_SECRET_XYZ789",
        "JWT_SIG": "SNTL_SIGNATURE_SEGMENT_445566",
        "REFRESH_TOKEN": "SNTL_OPAQUE_REFRESH_TOK_778899",
        "TEMP_PASSWORD": "SNTL_GEN_PASS_XYZ_987",
    }
    full_jwt = (
        "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9."
        "eyJzdWIiOiJ1c2VyLTEyMyIsImFwcF9tZXRhZGF0YSI6eyJyb2xlIjoiY2l0aXplbiJ9fQ."
        + sentinels["JWT_SIG"]
    )

    test_script = textwrap.dedent(
        """
        import os
        import secrets
        import subprocess as sp
        import httpx
        import pytest
        from live_cloud_tests.auth_identities import DisposableIdentityProvisioner
        from live_cloud_tests.conftest import build_isolated_backend_env, managed_uvicorn_server
        from live_cloud_tests.resource_ledger import RunResourceLedger
        from live_cloud_tests.rpc_client import LiveCloudRpcClient
        from live_cloud_tests.safety_gate import (
            REQUIRED_DISPOSABLE_CONFIRMATION,
            validate_safety_gate,
        )

        def _cfg():
            return validate_safety_gate({
                "RUN_LIVE_SUPABASE_TESTS": "1",
                "ENVIRONMENT": "testing",
                "CONFIRM_DISPOSABLE_SUPABASE_PROJECT": REQUIRED_DISPOSABLE_CONFIRMATION,
                "EXPECTED_DISPOSABLE_SUPABASE_REF": "disposable1234567890",
                "SUPABASE_URL": "https://disposable1234567890.supabase.co",
                "SUPABASE_KEY": os.environ["TEST_ANON"],
                "SUPABASE_SERVICE_ROLE_KEY": os.environ["TEST_SVC"],
                "SUPABASE_AUTH_ENABLED": "True",
                "SUPABASE_STORAGE_BUCKET_INCIDENTS": "incident-evidence",
                "PERSISTENCE_TIMEOUT_SEC": "10.0",
                "SUPABASE_JWT_SECRET": os.environ["TEST_JWT_SEC"],
            })

        def test_s1_safety_gate_abort():
            validate_safety_gate({
                "RUN_LIVE_SUPABASE_TESTS": "0",
                "ENVIRONMENT": "testing",
                "CONFIRM_DISPOSABLE_SUPABASE_PROJECT": REQUIRED_DISPOSABLE_CONFIRMATION,
                "EXPECTED_DISPOSABLE_SUPABASE_REF": "disposable1234567890",
                "SUPABASE_URL": "https://disposable1234567890.supabase.co",
                "SUPABASE_KEY": os.environ["TEST_ANON"],
                "SUPABASE_SERVICE_ROLE_KEY": os.environ["TEST_SVC"],
                "SUPABASE_AUTH_ENABLED": "True",
                "SUPABASE_STORAGE_BUCKET_INCIDENTS": "incident-evidence",
                "SUPABASE_JWT_SECRET": os.environ["TEST_JWT_SEC"],
            })

        def test_s2_uvicorn_env_and_stderr_fail(tmp_path):
            cfg = _cfg()
            env_obj = build_isolated_backend_env(cfg, tmp_path / "audit.jsonl")
            class FakeProc:
                returncode = 1
                def poll(self): return 1
                def terminate(self): pass
                def wait(self, timeout=None): pass
            orig = sp.Popen
            def fake_popen(*a, **kw):
                kw["stderr"].write(f"ERR svc={os.environ['TEST_SVC']} sec={os.environ['TEST_JWT_SEC']}\\n")
                kw["stderr"].flush()
                return FakeProc()
            sp.Popen = fake_popen
            try:
                with managed_uvicorn_server(env_obj, tmp_path / "uv", 19997, startup_timeout_sec=1.0):
                    pass
            finally:
                sp.Popen = orig

        def test_s3_pyjwt_chain_password_and_refresh(monkeypatch):
            cfg = _cfg()
            ledger = RunResourceLedger(run_id="leaktest")
            monkeypatch.setattr(secrets, "token_urlsafe", lambda n: os.environ["TEST_PASS"])
            class FakeResp:
                def __init__(self, code, data):
                    self.status_code = code
                    self._data = data
                def json(self):
                    return self._data
            class FakeHttp:
                def post(self, url, headers=None, json=None):
                    if "admin/users" in url:
                        return FakeResp(201, {"id": "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11"})
                    return FakeResp(200, {
                        "access_token": os.environ["TEST_JWT"],
                        "refresh_token": os.environ["TEST_REFRESH"],
                    })
            prov = DisposableIdentityProvisioner(cfg, ledger, FakeHttp())
            prov.provision_all()

        def test_s4_rpc_error_and_captured_stdout_stderr(capsys):
            import sys as _sys
            cfg = _cfg()
            client = LiveCloudRpcClient(cfg)
            print("STDOUT LEAK:", os.environ["TEST_JWT"], os.environ["TEST_SVC"])
            print("STDERR LEAK:", os.environ["TEST_ANON"], os.environ["TEST_REFRESH"], file=_sys.stderr)
            class FakeClient:
                def __init__(self, *a, **kw): pass
                def __enter__(self): return self
                def __exit__(self, *a): pass
                def post(self, endpoint, json=None, headers=None):
                    class R:
                        status_code = 500
                        text = f"echo {os.environ['TEST_SVC']} {os.environ['TEST_JWT']}"
                        def json(self):
                            return {"code": "42501", "message": self.text}
                    return R()
            orig = httpx.Client
            httpx.Client = FakeClient
            try:
                client._call_rpc_sync("reserve_photo_attachment_rpc", {"p_x": 1})
            finally:
                httpx.Client = orig

        @pytest.fixture
        def _teardown_exploder():
            from live_cloud_tests.safety_gate import SecretString
            cfg = _cfg()
            pw = SecretString(os.environ["TEST_PASS"] + "!9Aa")
            yield
            raise RuntimeError(f"teardown boom {cfg.supabase_service_role_key.expose()} {pw.expose()}")

        def test_s5_teardown_exception(_teardown_exploder):
            assert True
        """
    )

    test_file = tmp_path / "test_secret_leak_matrix.py"
    test_file.write_text(test_script, encoding="utf-8")

    child_env = {
        **os.environ,
        "PYTHONPATH": str(BACKEND_DIR),
        "PYTHONDONTWRITEBYTECODE": "1",
        "TEST_ANON": sentinels["ANON_KEY"],
        "TEST_SVC": sentinels["SVC_KEY"],
        "TEST_JWT_SEC": sentinels["JWT_SECRET"],
        "TEST_JWT": full_jwt,
        "TEST_REFRESH": sentinels["REFRESH_TOKEN"],
        "TEST_PASS": sentinels["TEMP_PASSWORD"],
    }
    proc = subprocess.run(
        [
            sys.executable,
            "-m",
            "pytest",
            str(test_file),
            "-p",
            "no:cacheprovider",
            "-p",
            "live_cloud_tests.conftest",
            *pytest_flags,
        ],
        cwd=str(tmp_path),
        env=child_env,
        capture_output=True,
        text=True,
    )
    rendered = proc.stdout + "\n" + proc.stderr
    assert proc.returncode == 1
    assert "5 failed" in rendered or "1 error" in rendered
    assert full_jwt not in rendered, f"Full JWT leaked under flags={pytest_flags}"
    for key, val in sentinels.items():
        assert val not in rendered, (
            f"Sentinel {key} leaked under pytest flags={pytest_flags}!\n"
            + "\n".join(l for l in rendered.splitlines() if val in l)
        )


@pytest.mark.parametrize(
    "pytest_flags",
    [
        [],
        ["-vv"],
        ["--showlocals"],
        ["-vv", "--showlocals"],
    ],
)
def test_uvicorn_stderr_boundary_scrubs_before_truncation_across_all_modes(
    tmp_path: Path,
    pytest_flags: list[str],
) -> None:
    """
    SEC-AUD-02-V3 regression test: verify complete Uvicorn stderr is scrubbed BEFORE slicing
    to the trailing 400 characters on both premature exit and startup timeout error branches,
    and verify temporary `uvicorn_stderr.log` files are unlinked after teardown.
    """
    svc_sentinel = "sb_secret_SNTL_SVC_33445566"
    svc_fragments = ("SVC_33445566", "SNTL_SVC_")
    jwt_sig_exit = "SNTL_EXIT_JWT_SIG_998877665544"
    jwt_sig_timeout = "SNTL_TOUT_JWT_SIG_112233445566"
    jwt_hdr = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9"
    jwt_payload = "eyJzdWIiOiJhMGVlYmM5OS05YzBiLTRlZjgtYmI2ZC02YmI5YmQzODBhMTEifQ"
    full_jwt_exit = f"{jwt_hdr}.{jwt_payload}.{jwt_sig_exit}"
    full_jwt_timeout = f"{jwt_hdr}.{jwt_payload}.{jwt_sig_timeout}"

    work_root = tmp_path / "uv_work"
    subdirs = ("uv_exit_svc", "uv_exit_jwt", "uv_tout_svc", "uv_tout_jwt")

    test_script = textwrap.dedent(
        """
        import os
        import subprocess as sp
        from pathlib import Path
        import httpx
        from live_cloud_tests.conftest import build_isolated_backend_env, managed_uvicorn_server
        from live_cloud_tests.safety_gate import (
            REQUIRED_DISPOSABLE_CONFIRMATION,
            validate_safety_gate,
        )

        def _cfg():
            return validate_safety_gate({
                "RUN_LIVE_SUPABASE_TESTS": "1",
                "ENVIRONMENT": "testing",
                "CONFIRM_DISPOSABLE_SUPABASE_PROJECT": REQUIRED_DISPOSABLE_CONFIRMATION,
                "EXPECTED_DISPOSABLE_SUPABASE_REF": "disposable1234567890",
                "SUPABASE_URL": "https://disposable1234567890.supabase.co",
                "SUPABASE_KEY": os.environ["B_ANON"],
                "SUPABASE_SERVICE_ROLE_KEY": os.environ["B_SVC"],
                "SUPABASE_AUTH_ENABLED": "True",
                "SUPABASE_STORAGE_BUCKET_INCIDENTS": "incident-evidence",
                "PERSISTENCE_TIMEOUT_SEC": "10.0",
                "SUPABASE_JWT_SECRET": os.environ["B_JWT_SEC"],
            })

        def _run_boundary_case(subdir: str, payload: str, *, premature_exit: bool) -> None:
            cfg = _cfg()
            work_root = Path(os.environ["UV_WORK_ROOT"])
            env_obj = build_isolated_backend_env(cfg, work_root / f"{subdir}_audit.jsonl")

            class FakeProc:
                returncode = 1 if premature_exit else None
                def poll(self):
                    return 1 if premature_exit else None
                def terminate(self):
                    pass
                def wait(self, timeout=None):
                    return 0
                def kill(self):
                    pass

            class UnhealthyProbeClient:
                def __init__(self, *args, **kwargs):
                    assert kwargs.get("trust_env") is False
                def __enter__(self):
                    return self
                def __exit__(self, *args):
                    pass
                def get(self, url):
                    class R:
                        status_code = 503
                    return R()

            orig_popen = sp.Popen
            orig_client = httpx.Client
            def fake_popen(*args, **kwargs):
                kwargs["stderr"].write(payload)
                kwargs["stderr"].flush()
                return FakeProc()

            sp.Popen = fake_popen
            if not premature_exit:
                httpx.Client = UnhealthyProbeClient
            try:
                timeout_sec = 1.0 if premature_exit else 0.05
                with managed_uvicorn_server(env_obj, work_root / subdir, 19986, startup_timeout_sec=timeout_sec):
                    pass
            finally:
                sp.Popen = orig_popen
                httpx.Client = orig_client

        def test_premature_exit_svc_400_boundary():
            _run_boundary_case(
                "uv_exit_svc",
                ("A" * 100) + os.environ["B_SVC"] + ("B" * 388),
                premature_exit=True,
            )

        def test_premature_exit_jwt_400_boundary():
            _run_boundary_case(
                "uv_exit_jwt",
                ("A" * 50) + os.environ["B_JWT_EXIT"] + ("B" * 388),
                premature_exit=True,
            )

        def test_startup_timeout_svc_400_boundary():
            _run_boundary_case(
                "uv_tout_svc",
                ("A" * 100) + os.environ["B_SVC"] + ("B" * 388),
                premature_exit=False,
            )

        def test_startup_timeout_jwt_400_boundary():
            _run_boundary_case(
                "uv_tout_jwt",
                ("A" * 50) + os.environ["B_JWT_TOUT"] + ("B" * 388),
                premature_exit=False,
            )
        """
    )

    test_file = tmp_path / "test_uvicorn_boundary_leak.py"
    test_file.write_text(test_script, encoding="utf-8")

    child_env = {
        **os.environ,
        "PYTHONPATH": str(BACKEND_DIR),
        "PYTHONDONTWRITEBYTECODE": "1",
        "UV_WORK_ROOT": str(work_root),
        "B_ANON": "sb_publishable_SNTL_ANON_boundary_01",
        "B_SVC": svc_sentinel,
        "B_JWT_SEC": "SNTL_JWT_SECRET_boundary_0123456789",
        "B_JWT_EXIT": full_jwt_exit,
        "B_JWT_TOUT": full_jwt_timeout,
    }
    proc = subprocess.run(
        [
            sys.executable,
            "-m",
            "pytest",
            str(test_file),
            "-p",
            "no:cacheprovider",
            "-p",
            "live_cloud_tests.conftest",
            *pytest_flags,
        ],
        cwd=str(tmp_path),
        env=child_env,
        capture_output=True,
        text=True,
    )
    rendered = proc.stdout + "\n" + proc.stderr
    assert proc.returncode == 1
    assert "4 failed" in rendered, rendered

    forbidden_literals = (
        svc_sentinel,
        *svc_fragments,
        full_jwt_exit,
        jwt_sig_exit,
        "998877665544",
        full_jwt_timeout,
        jwt_sig_timeout,
        "112233445566",
    )
    for secret_lit in forbidden_literals:
        assert secret_lit not in rendered, (
            f"Secret or boundary fragment {secret_lit!r} leaked under flags={pytest_flags}!\n"
            + "\n".join(line for line in rendered.splitlines() if secret_lit in line)
        )

    for subdir in subdirs:
        assert not (work_root / subdir / "uvicorn_stderr.log").exists()


# ---------------------------------------------------------------------------
# SEC-AUD-03 & Defense-in-Depth: External API Bypass Ban & Override Guards
# ---------------------------------------------------------------------------


@pytest.mark.parametrize(
    "bad_api_url",
    [
        "https://prod.example.com",
        "http://192.168.1.50:8000",
        "http://127.0.0.1:8000",
        "   ",
        "\t",
    ],
)
def test_drainx_live_api_base_url_is_strictly_forbidden(bad_api_url: str) -> None:
    """Verify DRAINX_LIVE_API_BASE_URL fails closed for any value including whitespace-only."""
    env = _make_valid_env(DRAINX_LIVE_API_BASE_URL=bad_api_url)
    with pytest.raises(SafetyGateError, match="DRAINX_LIVE_API_BASE_URL is forbidden"):
        validate_safety_gate(env)


def test_build_isolated_backend_env_strips_ambient_and_blocks_remote_overrides(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    cfg = validate_safety_gate(_make_valid_env())
    monkeypatch.setenv("SUPABASE_URL", "https://ambientprodref999.supabase.co")
    monkeypatch.setenv("SUPABASE_SERVICE_ROLE_KEY", "ambient_prod_secret_key")
    monkeypatch.setenv("DATABASE_URL", "postgres://prod:secret@db.prod/postgres")
    monkeypatch.setenv("HTTP_PROXY", "http://evil-proxy.example:8080")
    monkeypatch.setenv("HTTPS_PROXY", "http://evil-proxy.example:8080")
    monkeypatch.setenv("ALL_PROXY", "socks5://evil-proxy.example:1080")
    monkeypatch.setenv("http_proxy", "http://evil-proxy.example:8080")
    monkeypatch.setenv("https_proxy", "http://evil-proxy.example:8080")
    monkeypatch.setenv("all_proxy", "socks5://evil-proxy.example:1080")

    audit_path = tmp_path / "isolated_audits.jsonl"
    isolated = build_isolated_backend_env(cfg, audit_path, BACKEND_DIR)
    assert isinstance(isolated, RedactedEnv)
    assert isolated["SUPABASE_URL"] == cfg.supabase_url
    assert isolated["SUPABASE_SERVICE_ROLE_KEY"] == _DUMMY_SVC_KEY
    assert isolated["SUPABASE_AUTH_ENABLED"] == "True"
    assert isolated["SUPABASE_STORAGE_BUCKET_INCIDENTS"] == "incident-evidence"
    assert isolated["DATABASE_URL"] == ""
    assert isolated["DRAINX_AUDIT_LOG_PATH"] == str(audit_path)
    for proxy_key in ("HTTP_PROXY", "HTTPS_PROXY", "ALL_PROXY", "http_proxy", "https_proxy", "all_proxy"):
        assert proxy_key not in isolated

    # repr/str must redact secrets
    assert _DUMMY_SVC_KEY not in repr(isolated)
    assert _DUMMY_ANON_KEY not in repr(isolated)

    # Loopback outage override and empty DATABASE_URL clear are allowed
    outage = build_isolated_backend_env(
        cfg,
        audit_path,
        BACKEND_DIR,
        overrides={"SUPABASE_URL": "http://127.0.0.1:19999", "DATABASE_URL": ""},
    )
    assert outage["SUPABASE_URL"] == "http://127.0.0.1:19999"
    assert outage["DATABASE_URL"] == ""

    # Remote SUPABASE_URL, proxy, DATABASE_URL, or DRAINX_LIVE_API_BASE_URL overrides are forbidden
    for bad_override in (
        {"SUPABASE_URL": "https://other-project.supabase.co"},
        {"SUPABASE_URL": "http://10.0.0.5:8000"},
        {"DRAINX_LIVE_API_BASE_URL": "http://127.0.0.1:8000"},
        {"HTTP_PROXY": "http://evil-proxy.example:8080"},
        {"HTTPS_PROXY": "http://evil-proxy.example:8080"},
        {"ALL_PROXY": "socks5://evil-proxy.example:1080"},
        {"http_proxy": "http://evil-proxy.example:8080"},
        {"https_proxy": "http://evil-proxy.example:8080"},
        {"all_proxy": "socks5://evil-proxy.example:1080"},
        {"DATABASE_URL": "postgresql://prod:secret@db.prod/postgres"},
        {"DATABASE_URL": "   "},
        {"SUPABASE_URL": cfg.supabase_url, "HTTPS_PROXY": "http://evil-proxy.example:8080"},
    ):
        with pytest.raises(SafetyGateError):
            build_isolated_backend_env(cfg, audit_path, BACKEND_DIR, overrides=bad_override)


# ---------------------------------------------------------------------------
# SEC-AUD-04: Pre-Upload Ledger Registration & HTTP 404 Cleanup Idempotency
# ---------------------------------------------------------------------------


def test_ledger_pre_registration_handles_interrupted_upload_and_404_idempotency() -> None:
    ledger = RunResourceLedger(run_id="run_12345")
    inc_id = "INC-12345678"
    pre_path_404 = f"{inc_id}/sha256_{'a' * 64}.jpg"
    pre_path_200 = f"{inc_id}/sha256_{'b' * 64}.png"
    untracked_inc_path = f"INC-99999999/sha256_{'c' * 64}.jpg"

    ledger.record_incident(inc_id)
    # Simulate pre-upload registration followed by interrupted/failing upload
    ledger.record_storage_object(pre_path_404)
    with pytest.raises(RuntimeError, match="interrupted upload"):
        raise RuntimeError("simulated interrupted upload timeout")

    assert pre_path_404 in ledger.storage_object_paths
    ledger.record_storage_object(pre_path_200)
    ledger.record_storage_object(untracked_inc_path)
    ledger.record_storage_object("invalid/path.exe")

    cfg = validate_safety_gate(_make_valid_env())

    class MockClient:
        def __init__(self) -> None:
            self.deleted_prefixes: list[str] = []

        def request(self, method: str, url: str, json: dict[str, Any], headers: dict[str, str]) -> Any:
            assert headers["Authorization"].startswith("Bearer ")
            prefix = json["prefixes"][0]
            self.deleted_prefixes.append(prefix)

            class DummyResp:
                status_code = 404 if prefix == pre_path_404 else 200

            return DummyResp()

    mock = MockClient()
    result = ledger.cleanup_storage_objects(config=cfg, http_client=mock)  # type: ignore[arg-type]

    # Both HTTP 404 (never uploaded remotely) and HTTP 200 are cleanly marked deleted
    assert pre_path_404 in result["deleted"]
    assert pre_path_200 in result["deleted"]
    assert result["failed"] == []
    assert untracked_inc_path in result["skipped"]
    assert "invalid/path.exe" in result["skipped"]
    assert untracked_inc_path not in mock.deleted_prefixes


def _make_dummy_identity_bundle() -> IdentityBundle:
    def _id(label: str, uid: str, meta: dict[str, Any]) -> ProvisionedIdentity:
        return ProvisionedIdentity(
            label=label,
            user_id=uid,
            email=f"dummy-{label}@example.test",
            app_metadata=meta,
            access_token=SecretString(f"eyJhbGciOiJIUzI1NiJ9.dummy_{label}_payload.dummy_{label}_sig"),
            jwt_alg="HS256",
            jwt_kid=None,
        )

    return IdentityBundle(
        citizen=_id("citizen", "11111111-1111-4111-8111-111111111111", {"role": "citizen"}),
        municipality=_id("municipality", "22222222-2222-4222-8222-222222222222", {"role": "municipality"}),
        assigned_worker=_id(
            "assigned_worker",
            "33333333-3333-4333-8333-333333333333",
            {"role": "worker", "team": "TEAM-ALPHA"},
        ),
        unassigned_worker=_id(
            "unassigned_worker",
            "44444444-4444-4444-8444-444444444444",
            {"role": "worker", "team": "TEAM-BETA"},
        ),
        admin_recovery=_id("admin_recovery", "55555555-5555-4555-8555-555555555555", {"role": "admin"}),
    )


def _extract_multipart_file(req: httpx.Request) -> tuple[str, bytes]:
    raw_msg = (
        b"Content-Type: "
        + req.headers["content-type"].encode("latin-1")
        + b"\r\n\r\n"
        + req.content
    )
    parsed = BytesParser().parsebytes(raw_msg)
    for part in parsed.get_payload():
        filename = part.get_filename()
        if filename:
            payload = part.get_payload(decode=True)
            assert isinstance(payload, bytes)
            return filename, payload
    raise AssertionError("Multipart request did not include an uploaded file part.")


def test_negative_path_uploads_pre_register_and_cleanup_on_unexpected_200() -> None:
    """
    SEC-AUD-04-V3 regression test: verify negative-path uploads in `test_02` (`unauth.jpg`)
    and `test_03` (`late.jpg`) register exact canonical Storage paths BEFORE the HTTP request,
    preserve expected 403/400 assertions, tolerate duplicate registration, and remain tracked
    for canonical-only cleanup if the server unexpectedly returns HTTP 200.
    """
    cfg = validate_safety_gate(_make_valid_env())
    identities = _make_dummy_identity_bundle()
    base_url = "http://127.0.0.1:19998"

    def _run_offline_scenario(*, unexpected_200: bool) -> tuple[RunResourceLedger, list[str]]:
        ledger = RunResourceLedger(run_id="neg_reg")
        seq = {"n": 0}
        stored_photos: dict[str, tuple[bytes, str]] = {}
        incident_photos: dict[str, list[str]] = {}
        team_only_incidents: set[str] = set()
        rejected_incidents: set[str] = set()
        observed_negative_paths: list[str] = []

        def api_handler(req: httpx.Request) -> httpx.Response:
            path = req.url.path
            method = req.method
            if method == "POST" and path == "/api/v1/incidents":
                seq["n"] += 1
                inc_id = f"INC-MOCK-{seq['n']:04d}"
                incident_photos[inc_id] = []
                return httpx.Response(201, json={"id": inc_id, "status": "REPORTED", "photos": []})

            parts = path.strip("/").split("/")
            if len(parts) == 5 and parts[:3] == ["api", "v1", "incidents"] and parts[4] == "photos":
                inc_id = parts[3]
                if method == "POST":
                    filename, raw_bytes = _extract_multipart_file(req)
                    san_bytes, mime, ext = _sanitize_image_bytes_pure_pil(raw_bytes)
                    sha = hashlib.sha256(san_bytes).hexdigest()
                    obj_path = f"{inc_id}/sha256_{sha}{ext}"
                    assert obj_path in ledger.storage_object_paths, (
                        f"Upload {filename!r} did not pre-register {obj_path} before HTTP request!"
                    )
                    assert _CANONICAL_OBJECT_PATH_PATTERN.match(obj_path)
                    # Duplicate registration must remain idempotent
                    count_before = ledger.storage_object_paths.count(obj_path)
                    ledger.record_storage_object(obj_path)
                    assert ledger.storage_object_paths.count(obj_path) == count_before == 1

                    if filename in ("unauth.jpg", "late.jpg"):
                        observed_negative_paths.append(obj_path)
                        if not unexpected_200:
                            code = 403 if filename == "unauth.jpg" else 400
                            return httpx.Response(code, json={"detail": "denied"})

                    stored_photos[obj_path] = (san_bytes, mime)
                    incident_photos.setdefault(inc_id, []).append(obj_path)
                    return httpx.Response(
                        200,
                        json={"id": inc_id, "photos": list(incident_photos[inc_id])},
                    )

            if len(parts) == 5 and parts[:3] == ["api", "v1", "incidents"] and parts[4] in ("verify", "assign", "reject"):
                inc_id = parts[3]
                action = parts[4]
                if action == "verify":
                    return httpx.Response(200, json={"id": inc_id, "status": "VERIFIED"})
                if action == "assign":
                    body = json.loads(req.content.decode("utf-8"))
                    if body.get("assignment_type") == "INDIVIDUAL":
                        team_only_incidents.discard(inc_id)
                    else:
                        team_only_incidents.add(inc_id)
                    return httpx.Response(200, json={"id": inc_id, "assigned_team_id": body["assigned_to"]})
                rejected_incidents.add(inc_id)
                return httpx.Response(200, json={"id": inc_id, "status": "REJECTED"})

            if len(parts) == 6 and parts[:3] == ["api", "v1", "incidents"] and parts[4] == "photos" and method == "GET":
                inc_id, fn = parts[3], parts[5]
                auth_hdr = req.headers.get("authorization", "")
                obj_path = f"{inc_id}/{fn}"
                if inc_id in team_only_incidents and identities.unassigned_worker.access_token.expose() in auth_hdr:
                    return httpx.Response(403, json={"detail": "forbidden"})
                if inc_id in rejected_incidents and identities.municipality.access_token.expose() not in auth_hdr:
                    return httpx.Response(404, json={"detail": "not found"})
                if obj_path in stored_photos:
                    content, mime = stored_photos[obj_path]
                    return httpx.Response(
                        200,
                        content=content,
                        headers={
                            "Content-Type": mime,
                            "X-Content-Type-Options": "nosniff",
                            "Cache-Control": "private, no-store, max-age=0",
                            "Pragma": "no-cache",
                            "Vary": "Authorization",
                        },
                    )
                return httpx.Response(404)

            if len(parts) == 5 and parts[:4] == ["api", "v1", "incidents", "photos"] and method == "GET":
                return httpx.Response(404, json={"detail": "legacy route disabled"})

            raise AssertionError(f"Unexpected mock request: {method} {path}")

        def _image_gen(img_format: str = "JPEG") -> tuple[bytes, bytes, str, str, str]:
            return generate_unique_test_image(img_format)

        with httpx.Client(transport=httpx.MockTransport(api_handler), trust_env=False) as client:
            if not unexpected_200:
                live_validation.test_02_municipal_and_worker_retrieval_tenancy_and_security_headers(
                    identities, client, base_url, ledger, _image_gen
                )
                live_validation.test_03_rejected_incident_privacy_restrictions(
                    identities, client, base_url, ledger, _image_gen
                )
            else:
                with pytest.raises(AssertionError):
                    live_validation.test_02_municipal_and_worker_retrieval_tenancy_and_security_headers(
                        identities, client, base_url, ledger, _image_gen
                    )
                with pytest.raises(AssertionError):
                    live_validation.test_03_rejected_incident_privacy_restrictions(
                        identities, client, base_url, ledger, _image_gen
                    )

        return ledger, observed_negative_paths

    # Case 1: Normal 403 / 400 behavior -> both negative uploads pre-registered & tests pass
    ledger_ok, neg_paths_ok = _run_offline_scenario(unexpected_200=False)
    assert len(neg_paths_ok) == 2
    for neg_p in neg_paths_ok:
        assert neg_p in ledger_ok.storage_object_paths
        assert _CANONICAL_OBJECT_PATH_PATTERN.match(neg_p)

    # Case 2: Unexpected HTTP 200 regression -> tests fail, BOTH objects remain registered & cleanup deletes only canonical tracked paths
    ledger_200, neg_paths_200 = _run_offline_scenario(unexpected_200=True)
    assert len(neg_paths_200) == 2
    for neg_p in neg_paths_200:
        assert neg_p in ledger_200.storage_object_paths

    off_ledger = f"INC-UNRELATED/sha256_{'f' * 64}.jpg"
    invalid_path = "../escape.jpg"
    ledger_200.record_storage_object(off_ledger)
    ledger_200.record_storage_object(invalid_path)

    deleted_prefixes: list[str] = []

    def cleanup_handler(req: httpx.Request) -> httpx.Response:
        body = json.loads(req.content.decode("utf-8"))
        deleted_prefixes.extend(body["prefixes"])
        return httpx.Response(200, json=[])

    with httpx.Client(transport=httpx.MockTransport(cleanup_handler), trust_env=False) as cleanup_hc:
        cleanup_res = ledger_200.cleanup_storage_objects(cfg, http_client=cleanup_hc)

    for neg_p in neg_paths_200:
        assert neg_p in cleanup_res["deleted"]
        assert neg_p in deleted_prefixes
    assert cleanup_res["failed"] == []
    assert set(cleanup_res["skipped"]) == {off_ledger, invalid_path}
    assert off_ledger not in deleted_prefixes
    assert invalid_path not in deleted_prefixes
    assert "app" not in sys.modules


# ---------------------------------------------------------------------------
# SEC-AUD-05: Teardown Independence, Resource-Ledger Fixture & Subprocess Handles
# ---------------------------------------------------------------------------


def test_independent_teardown_survives_storage_or_auth_failure_and_scrubs_errors() -> None:
    secret_sentinel = "sb_secret_teardown_leak_check_999"
    SECRET_REGISTRY.register(secret_sentinel)

    calls: list[str] = []

    def fail_storage() -> dict[str, Any]:
        calls.append("storage")
        raise RuntimeError(f"storage boom {secret_sentinel}")

    def ok_auth() -> dict[str, Any]:
        calls.append("auth")
        return {"deleted": ["u1"], "failed": []}

    st_res, au_res = run_independent_session_teardown(fail_storage, ok_auth)
    assert calls == ["storage", "auth"]
    assert "error" in st_res and secret_sentinel not in st_res["error"]
    assert au_res == {"deleted": ["u1"], "failed": []}

    calls.clear()

    def ok_storage() -> dict[str, Any]:
        calls.append("storage")
        return {"deleted": ["p1"], "failed": []}

    def fail_auth() -> dict[str, Any]:
        calls.append("auth")
        raise RuntimeError(f"auth boom {secret_sentinel}")

    st_res2, au_res2 = run_independent_session_teardown(ok_storage, fail_auth)
    assert calls == ["storage", "auth"]
    assert st_res2 == {"deleted": ["p1"], "failed": []}
    assert "error" in au_res2 and secret_sentinel not in au_res2["error"]


def test_resource_ledger_fixture_tears_down_storage_without_cloud_identities(
    tmp_path: Path,
) -> None:
    """Verify `resource_ledger` session teardown cleans Storage even without `cloud_identities`."""
    child_test = tmp_path / "test_ledger_only.py"
    marker_file = tmp_path / "cleanup_invoked.json"
    child_test.write_text(
        textwrap.dedent(
            f"""
            import json
            from pathlib import Path

            def test_uses_only_resource_ledger(resource_ledger, live_http_client):
                def _deny_network(*a, **kw):
                    raise AssertionError("Offline test attempted real network call!")
                live_http_client.request = _deny_network
                resource_ledger.record_incident("INC-LEDGER-1")
                path = f"INC-LEDGER-1/sha256_{{'a'*64}}.jpg"
                resource_ledger.record_storage_object(path)
                def fake_cleanup(config, http_client=None):
                    Path({str(marker_file)!r}).write_text(json.dumps(resource_ledger.storage_object_paths))
                    return {{"deleted": [path], "failed": [], "skipped": []}}
                resource_ledger.cleanup_storage_objects = fake_cleanup
                assert path in resource_ledger.storage_object_paths
            """
        ),
        encoding="utf-8",
    )
    env = {
        **os.environ,
        **_make_valid_env(),
        "PYTHONPATH": str(BACKEND_DIR),
        "PYTHONDONTWRITEBYTECODE": "1",
    }
    proc = subprocess.run(
        [
            sys.executable,
            "-m",
            "pytest",
            str(child_test),
            "-p",
            "no:cacheprovider",
            "-p",
            "live_cloud_tests.conftest",
            "-s",
        ],
        cwd=str(tmp_path),
        env=env,
        capture_output=True,
        text=True,
    )
    assert proc.returncode == 0, proc.stdout + proc.stderr
    assert marker_file.exists(), "resource_ledger session teardown did not invoke cleanup_storage_objects!"
    assert json.loads(marker_file.read_text(encoding="utf-8")) == [
        f"INC-LEDGER-1/sha256_{'a' * 64}.jpg"
    ]


def test_managed_uvicorn_closes_stderr_handle_on_popen_error_and_normal_exit(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
) -> None:
    opened_handles: list[Any] = []
    orig_open = builtins.open

    def tracking_open(*args: Any, **kwargs: Any) -> Any:
        fh = orig_open(*args, **kwargs)
        if args and "uvicorn_stderr.log" in str(args[0]):
            opened_handles.append(fh)
        return fh

    monkeypatch.setattr(builtins, "open", tracking_open)

    # 1. Popen raises OSError -> stderr file handle must STILL be closed
    def failing_popen(*args: Any, **kwargs: Any) -> Any:
        raise OSError("simulated spawn failure")

    monkeypatch.setattr(subprocess, "Popen", failing_popen)
    with pytest.raises(OSError, match="simulated spawn failure"):
        with managed_uvicorn_server({}, tmp_path / "uv_fail", 19991):
            pass
    assert len(opened_handles) == 1
    assert opened_handles[0].closed is True
    assert not (tmp_path / "uv_fail" / "uvicorn_stderr.log").exists()

    # 2. Normal exit -> child terminated, waited, and stderr handle closed
    events: list[str] = []

    class HealthyDummyProc:
        returncode = None

        def poll(self) -> Any:
            return None if "terminated" not in events else 0

        def terminate(self) -> None:
            events.append("terminated")

        def wait(self, timeout: float = 5.0) -> int:
            events.append("waited")
            return 0

        def kill(self) -> None:
            events.append("killed")

    class HealthyProbeClient:
        def __init__(self, *args: Any, **kwargs: Any) -> None:
            assert kwargs.get("trust_env") is False

        def __enter__(self) -> HealthyProbeClient:
            return self

        def __exit__(self, *args: Any) -> None:
            pass

        def get(self, url: str) -> Any:
            class R:
                status_code = 200

            return R()

    monkeypatch.setattr(subprocess, "Popen", lambda *a, **kw: HealthyDummyProc())
    monkeypatch.setattr(httpx, "Client", HealthyProbeClient)

    cfg = validate_safety_gate(_make_valid_env())
    safe_env = build_isolated_backend_env(cfg, tmp_path / "audit.jsonl")
    with managed_uvicorn_server(safe_env, tmp_path / "uv_ok", 19992) as base_url:
        assert base_url == "http://127.0.0.1:19992"

    assert events == ["terminated", "waited"]
    assert len(opened_handles) == 2
    assert opened_handles[1].closed is True
    assert not (tmp_path / "uv_ok" / "uvicorn_stderr.log").exists()


def test_provisioner_cleanup_skips_invalid_uuids() -> None:
    ledger = RunResourceLedger(run_id="test_run")
    valid_uuid = "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11"
    non_rfc_same_len = "-" * 36
    unhyphenated_same_len = "0" * 36
    malicious_id = "../admin/users/root"

    ledger.record_auth_user(valid_uuid)
    ledger.record_auth_user(non_rfc_same_len)
    ledger.record_auth_user(unhyphenated_same_len)
    ledger.record_auth_user(malicious_id)

    cfg = validate_safety_gate(_make_valid_env())

    class MockAuthClient:
        def __init__(self) -> None:
            self.deleted_urls: list[str] = []

        def delete(self, url: str, headers: dict[str, str]) -> Any:
            class DummyResp:
                status_code = 200

            self.deleted_urls.append(url)
            return DummyResp()

    mock = MockAuthClient()
    prov = DisposableIdentityProvisioner(config=cfg, ledger=ledger, http_client=mock)  # type: ignore[arg-type]
    res = prov.cleanup_users()

    assert res["deleted"] == [valid_uuid]
    assert set(res["skipped"]) == {non_rfc_same_len, unhyphenated_same_len, malicious_id}


# ---------------------------------------------------------------------------
# SEC-AUD-06: Strict Validation Tightening
# ---------------------------------------------------------------------------


@pytest.mark.parametrize(
    "bad_ref",
    [
        "",
        "abc",
        "UPPERCASE123",
        "has.dot.ref",
        "has/slash",
        "has-hyphen-ref",
        "a" * 33,
        f"{_VALID_REF}\n",
        f"{_VALID_REF}\r",
    ],
)
def test_missing_or_invalid_project_ref_fails_closed(bad_ref: str) -> None:
    assert not PROJECT_REF_PATTERN.match(bad_ref)
    env = _make_valid_env(EXPECTED_DISPOSABLE_SUPABASE_REF=bad_ref)
    if bad_ref == "":
        del env["EXPECTED_DISPOSABLE_SUPABASE_REF"]
    with pytest.raises(SafetyGateError, match="EXPECTED_DISPOSABLE_SUPABASE_REF"):
        validate_safety_gate(env)


@pytest.mark.parametrize(
    "spoofed_url",
    [
        f"https://{_VALID_REF}.supabase.co.evil.com",
        f"https://evil.com/{_VALID_REF}.supabase.co",
        f"https://{_VALID_REF}.supabase.co@evil.com",
        f"https://other-{_VALID_REF}.supabase.co",
        f"http://{_VALID_REF}.supabase.co",
        f"https://{_VALID_REF}.supabase.co:8443",
        f"https://{_VALID_REF}.supabase.co:443",
        f"https://{_VALID_REF}.supabase.co:",
        f"https://{_VALID_REF}.supabase.co/rest/v1",
        f"https://{_VALID_REF}.supabase.co?foo=bar",
        f"https://{_VALID_REF}.supabase.co?",
        f"https://{_VALID_REF}.supabase.co#frag",
        f"https://{_VALID_REF}.supabase.co#",
        f" https://{_VALID_REF}.supabase.co ",
        f"https://{_VALID_REF}.supabase.co\t",
        f"https://{_VALID_REF}.supabase.co\n",
        f"https://{_VALID_REF}\x00.supabase.co",
        f"https://{_VALID_REF}\x7f.supabase.co",
        "",
    ],
)
def test_supabase_url_rejects_substring_and_scheme_spoofing(spoofed_url: str) -> None:
    with pytest.raises(SafetyGateError):
        validate_exact_supabase_url(spoofed_url, _VALID_REF)

    with pytest.raises(SafetyGateError):
        validate_safety_gate(_make_valid_env(SUPABASE_URL=spoofed_url))


def test_canonical_object_path_and_uuid_strict_validation() -> None:
    sha = "a" * 64
    for valid_p in (
        f"INC-1234/sha256_{sha}.jpg",
        f"INC_ABC_99/sha256_{sha}.png",
        f"inc-1/sha256_{sha}.webp",
    ):
        assert _CANONICAL_OBJECT_PATH_PATTERN.match(valid_p)

    for invalid_p in (
        f"INC-1234/sha256_{sha}.jpg\n",
        f"INC-1234/sha256_{sha}.exe",
        f"INC-1234/sha256_{'a'*63}.jpg",
        f"INC-1234/sha256_{sha}.jpeg",
        f"/INC-1234/sha256_{sha}.jpg",
    ):
        assert not _CANONICAL_OBJECT_PATH_PATTERN.match(invalid_p)

    assert UUID_PATTERN.match("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11")
    for bad_uid in (
        "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11\n",
        "-" * 36,
        "0" * 36,
        "g0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11",
        "not-a-uuid",
        "",
    ):
        assert not UUID_PATTERN.match(bad_uid)


# ---------------------------------------------------------------------------
# SEC-AUD-07 & Defense-in-Depth: Lease Timing Math, Bucket Limit, trust_env=False
# ---------------------------------------------------------------------------


def test_lease_timing_contract_clock_skew_immune_and_no_stale_column() -> None:
    # 1. Verify duration comes purely from PostgreSQL (expires_at - created_at) + local monotonic time
    adm = LeaseTimingRecord(
        cleanup_id="clean_adm",
        created_at="2035-01-01T00:00:00Z",  # Extreme 9-year clock skew vs host!
        expires_at="2035-01-01T00:00:15Z",
        observed_mono=1000.0,
    )
    sys_l = LeaseTimingRecord(
        cleanup_id="clean_sys",
        created_at="2035-01-01T00:00:04+00:00",
        expires_at="2035-01-01T00:00:19+00:00",
        observed_mono=1004.0,
    )
    # Maximum deadline is sys_l: 1004.0 + 15.0 = 1019.0. At now=1005.0 + buffer 1.5 -> 15.5s
    wait = compute_remaining_lease_wait_sec([adm, sys_l], now_mono=1005.0, buffer_sec=1.5)
    assert wait == pytest.approx(15.5)

    # Past max deadline + buffer -> 0.0
    assert compute_remaining_lease_wait_sec([adm, sys_l], now_mono=1025.0, buffer_sec=1.5) == 0.0

    # Invalid/missing timestamps raise ValueError
    with pytest.raises(ValueError):
        compute_remaining_lease_wait_sec([], now_mono=1000.0)
    with pytest.raises(ValueError):
        compute_remaining_lease_wait_sec(
            [LeaseTimingRecord("c1", "2026-01-01T00:00:15Z", "2026-01-01T00:00:00Z", 100.0)],
            now_mono=100.0,
        )
    with pytest.raises(ValueError):
        compute_remaining_lease_wait_sec(
            [LeaseTimingRecord("c1", "2026-01-01T00:00:00Z", "", 100.0)],
            now_mono=100.0,
        )

    # Verify live test source uses `expires_at` (never `lease_expires_at`) and `compute_remaining_lease_wait_sec`
    live_src = (BACKEND_DIR / "live_cloud_tests" / "test_supabase_live_cloud_validation.py").read_text(
        encoding="utf-8"
    )
    assert "lease_expires_at" not in live_src
    assert '"expires_at"' in live_src
    assert "compute_remaining_lease_wait_sec" in live_src


def test_bucket_size_limit_reconciled_with_app_config_and_httpx_trust_env_disabled() -> None:
    # AST check config.py MAX_PHOTO_SIZE_BYTES without importing app.core.config
    config_src = (BACKEND_DIR / "app" / "core" / "config.py").read_text(encoding="utf-8-sig")
    tree = ast.parse(config_src)
    max_photo_val = None
    for node in ast.walk(tree):
        if isinstance(node, ast.AnnAssign) and isinstance(node.target, ast.Name):
            if node.target.id == "MAX_PHOTO_SIZE_BYTES":
                max_photo_val = eval(compile(ast.Expression(node.value), "<ast>", "eval"))  # noqa: S307
    assert max_photo_val == REQUIRED_BUCKET_MAX_SIZE_BYTES == 5242880

    live_src = (BACKEND_DIR / "live_cloud_tests" / "test_supabase_live_cloud_validation.py").read_text(
        encoding="utf-8"
    )
    assert "10485760" not in live_src
    assert "REQUIRED_BUCKET_MAX_SIZE_BYTES" in live_src

    # Verify httpx.Client calls inside live_cloud_tests explicitly pass trust_env=False
    for mod_name in ("conftest.py", "resource_ledger.py", "rpc_client.py"):
        mod_src = (BACKEND_DIR / "live_cloud_tests" / mod_name).read_text(encoding="utf-8")
        assert "httpx.Client(" in mod_src
        assert "trust_env=False" in mod_src


def test_preflight_bucket_enforces_allowed_mime_types() -> None:
    """Verify `test_00` requires bucket `allowed_mime_types` to match JPEG, PNG, and WebP."""
    cfg = validate_safety_gate(_make_valid_env())
    identities = _make_dummy_identity_bundle()

    def _run_preflight(allowed_mimes: Any) -> None:
        def handler(req: httpx.Request) -> httpx.Response:
            p = req.url.path
            if p == "/rest/v1/field_teams":
                return httpx.Response(200, json=[{"team_id": "TEAM-ALPHA"}, {"team_id": "TEAM-BETA"}])
            if p == f"/storage/v1/bucket/{REQUIRED_BUCKET}":
                return httpx.Response(
                    200,
                    json={
                        "public": False,
                        "file_size_limit": REQUIRED_BUCKET_MAX_SIZE_BYTES,
                        "allowed_mime_types": allowed_mimes,
                    },
                )
            if p.startswith("/storage/v1/object/public/") or p.startswith("/rest/v1/rpc/"):
                return httpx.Response(403, json={"error": "forbidden"})
            raise AssertionError(f"Unexpected preflight request: {req.method} {p}")

        with httpx.Client(transport=httpx.MockTransport(handler), trust_env=False) as hc:
            live_validation.test_00_preflight_schema_and_private_bucket(cfg, identities, hc)

    _run_preflight(["image/jpeg", "image/png", "image/webp"])

    for bad_mimes in (
        None,
        ["image/jpeg", "image/png"],
        ["image/jpeg", "image/png", "image/webp", "image/svg+xml"],
    ):
        with pytest.raises(AssertionError):
            _run_preflight(bad_mimes)


# ---------------------------------------------------------------------------
# General Safety Gate & Contract Tests
# ---------------------------------------------------------------------------


def test_system_recovery_actor_and_ledger_match_repository_regexes() -> None:
    regexes = _extract_persistence_repo_regexes()
    assert ":" not in SYSTEM_RECOVERY_ACTOR_ID
    assert regexes["ACTOR_ID_PATTERN"].match(SYSTEM_RECOVERY_ACTOR_ID)

    ledger = RunResourceLedger(run_id="1795335000_abcd1234")
    key = ledger.make_idempotency_key("attach")
    cleanup_id = ledger.make_cleanup_id("orphan")
    audit_id = ledger.make_audit_id()
    lease = ledger.make_request_lease()

    assert regexes["IDEMPOTENCY_KEY_PATTERN"].match(key)
    assert regexes["CLEANUP_ID_PATTERN"].match(cleanup_id)
    assert regexes["AUDIT_ID_PATTERN"].match(audit_id)
    assert regexes["REQUEST_LEASE_PATTERN"].match(lease)

    ledger.record_auth_user("a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11")
    ledger.record_incident("INC-TEST-01")
    ledger.record_idempotency_key(key)
    ledger.record_storage_object(f"INC-TEST-01/sha256_{'a' * 64}.jpg")
    ledger.record_cleanup_id(cleanup_id)

    summary = ledger.summary_dict()
    assert summary["auth_users_count"] == 1
    assert summary["incidents_count"] == 1
    assert summary["storage_objects_count"] == 1
    assert "immutable" in summary["db_teardown_note"].lower()


def test_required_identities_match_exact_role_contract() -> None:
    by_label = {spec.label: spec for spec in REQUIRED_IDENTITIES}
    assert set(by_label.keys()) == {
        "citizen",
        "municipality",
        "assigned_worker",
        "unassigned_worker",
        "admin_recovery",
    }
    assert by_label["citizen"].app_metadata == {"role": "citizen"}
    assert by_label["municipality"].app_metadata == {"role": "municipality"}
    assert by_label["assigned_worker"].app_metadata == {"role": "worker", "team": "TEAM-ALPHA"}
    assert by_label["unassigned_worker"].app_metadata == {"role": "worker", "team": "TEAM-BETA"}
    assert by_label["admin_recovery"].app_metadata == {"role": "admin"}


def test_missing_or_zero_run_flag_fails_closed() -> None:
    env_missing = _make_valid_env()
    del env_missing["RUN_LIVE_SUPABASE_TESTS"]
    with pytest.raises(SafetyGateError, match="RUN_LIVE_SUPABASE_TESTS"):
        validate_safety_gate(env_missing)

    with pytest.raises(SafetyGateError, match="RUN_LIVE_SUPABASE_TESTS"):
        validate_safety_gate(_make_valid_env(RUN_LIVE_SUPABASE_TESTS="0"))


def test_missing_or_invalid_disposable_confirmation_fails_closed() -> None:
    env_missing = _make_valid_env()
    del env_missing["CONFIRM_DISPOSABLE_SUPABASE_PROJECT"]
    with pytest.raises(SafetyGateError, match="CONFIRM_DISPOSABLE_SUPABASE_PROJECT"):
        validate_safety_gate(env_missing)

    with pytest.raises(SafetyGateError, match="CONFIRM_DISPOSABLE_SUPABASE_PROJECT"):
        validate_safety_gate(_make_valid_env(CONFIRM_DISPOSABLE_SUPABASE_PROJECT="yes"))


def test_missing_or_identical_keys_fail_closed() -> None:
    env_no_key = _make_valid_env()
    del env_no_key["SUPABASE_KEY"]
    with pytest.raises(SafetyGateError, match="SUPABASE_KEY"):
        validate_safety_gate(env_no_key)

    env_no_svc = _make_valid_env()
    del env_no_svc["SUPABASE_SERVICE_ROLE_KEY"]
    with pytest.raises(SafetyGateError, match="SUPABASE_SERVICE_ROLE_KEY"):
        validate_safety_gate(env_no_svc)

    with pytest.raises(SafetyGateError, match="distinct from SUPABASE_KEY"):
        validate_safety_gate(
            _make_valid_env(
                SUPABASE_KEY=_DUMMY_ANON_KEY,
                SUPABASE_SERVICE_ROLE_KEY=_DUMMY_ANON_KEY,
            )
        )


@pytest.mark.parametrize("bad_auth_val", ["", "False", "false", "0", "no"])
def test_auth_disabled_or_missing_fails_closed(bad_auth_val: str) -> None:
    env = _make_valid_env(SUPABASE_AUTH_ENABLED=bad_auth_val)
    if bad_auth_val == "":
        del env["SUPABASE_AUTH_ENABLED"]
    with pytest.raises(SafetyGateError, match="SUPABASE_AUTH_ENABLED"):
        validate_safety_gate(env)


@pytest.mark.parametrize("bad_bucket", ["", "public", "incident-evidence-prod", "INCIDENT-EVIDENCE"])
def test_non_canonical_bucket_fails_closed(bad_bucket: str) -> None:
    env = _make_valid_env(SUPABASE_STORAGE_BUCKET_INCIDENTS=bad_bucket)
    if bad_bucket == "":
        del env["SUPABASE_STORAGE_BUCKET_INCIDENTS"]
    with pytest.raises(SafetyGateError, match="SUPABASE_STORAGE_BUCKET_INCIDENTS"):
        validate_safety_gate(env)


def test_production_environment_and_forbidden_refs_fail_closed() -> None:
    with pytest.raises(SafetyGateError, match="ENVIRONMENT"):
        validate_safety_gate(_make_valid_env(ENVIRONMENT="production"))

    with pytest.raises(SafetyGateError, match="FORBIDDEN_SUPABASE_REFS"):
        validate_safety_gate(
            _make_valid_env(FORBIDDEN_SUPABASE_REFS=f"prodref999, {_VALID_REF}")
        )


def test_valid_config_passes_and_redacts_secrets() -> None:
    cfg = validate_safety_gate(_make_valid_env())
    assert isinstance(cfg, DisposableCloudConfig)
    assert cfg.project_ref == _VALID_REF
    assert cfg.supabase_url == _VALID_URL
    assert cfg.bucket_name == "incident-evidence"
    assert cfg.auth_enabled is True
    assert cfg.persistence_timeout_sec == 10.0

    for rendered in (repr(cfg), str(cfg)):
        assert _DUMMY_ANON_KEY not in rendered
        assert _DUMMY_SVC_KEY not in rendered
        assert _DUMMY_JWT_SECRET not in rendered
        assert "<REDACTED>" in rendered

    secret_marker = "secret_leak_sentinel_do_not_echo_999"
    with pytest.raises(SafetyGateError) as exc_info:
        validate_safety_gate(
            _make_valid_env(
                SUPABASE_KEY=secret_marker,
                SUPABASE_SERVICE_ROLE_KEY=secret_marker,
                SUPABASE_JWT_SECRET=secret_marker,
                RUN_LIVE_SUPABASE_TESTS="0",
            )
        )
    assert secret_marker not in str(exc_info.value)
