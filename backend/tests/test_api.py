import time
import jwt
import pytest
from fastapi.testclient import TestClient

from app.core.config import settings
from tests.conftest import TEST_JWT_SECRET, TEST_SUPABASE_URL, create_test_token


def test_health_check(client: TestClient):
    response = client.get("/api/v1/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "healthy"
    assert "uptime_seconds" in data
    assert "mode" in data


def test_system_status(client: TestClient):
    response = client.get("/api/v1/status")
    assert response.status_code == 200
    data = response.json()
    assert data["system_name"] == "DRAIN-X"
    assert data["mode"] in ("SIMULATION", "HARDWARE")


def test_mode_switch(admin_client: TestClient):
    # Switch to HARDWARE (canonically normalizes to PHYSICAL)
    response = admin_client.post("/api/v1/status/mode", json={"mode": "HARDWARE"})
    assert response.status_code == 200
    assert response.json()["mode"] == "PHYSICAL"

    # Switch back to SIMULATION
    response = admin_client.post("/api/v1/status/mode", json={"mode": "SIMULATION"})
    assert response.status_code == 200
    assert response.json()["mode"] == "SIMULATION"


def test_telemetry_ingest_and_retrieve(client: TestClient):
    payload = {
        "sensor_id": "TEST_US_01",
        "section_id": "SEC_SCREENING",
        "sensor_type": "WATER_LEVEL",
        "value": 6.8,
        "unit": "cm",
        "source": "SIMULATED",
        "status": "OK"
    }
    # Ingest
    response = client.post("/api/v1/telemetry", json=payload)
    assert response.status_code == 201
    assert response.json()["status"] == "success"

    # Retrieve latest
    latest_resp = client.get("/api/v1/telemetry/latest")
    assert latest_resp.status_code == 200
    latest_data = latest_resp.json()["readings"]
    assert "TEST_US_01" in latest_data
    assert latest_data["TEST_US_01"]["value"] == 6.8

    # Retrieve history
    hist_resp = client.get("/api/v1/telemetry/history/TEST_US_01")
    assert hist_resp.status_code == 200
    assert hist_resp.json()["count"] >= 1


def test_alert_lifecycle(municipal_client: TestClient, client: TestClient):
    # Create alert (authenticated municipality)
    payload = {
        "section_id": "SEC_INFLOW",
        "alert_type": "HIGH_SURGE",
        "message": "Abnormal sudden surge in inflow",
        "severity": "HIGH",
        "context_data": {"inflow_lpm": 18.5},
    }
    create_resp = municipal_client.post("/api/v1/alerts", json=payload)
    assert create_resp.status_code == 201
    alert_id = create_resp.json()["alert_id"]
    assert alert_id is not None

    # List active alerts remains publicly accessible
    list_resp = client.get("/api/v1/alerts?active_only=true")
    assert list_resp.status_code == 200
    alerts = list_resp.json()
    assert any(a["alert_id"] == alert_id for a in alerts)

    # Resolve alert (authenticated municipality)
    resolve_resp = municipal_client.post(f"/api/v1/alerts/{alert_id}/resolve")
    assert resolve_resp.status_code == 200
    assert resolve_resp.json()["resolved"] is True


def test_alert_mutations_require_authorized_roles(client: TestClient, municipal_client: TestClient, admin_client: TestClient, monkeypatch):
    monkeypatch.setattr(settings, "SUPABASE_AUTH_ENABLED", True)
    monkeypatch.setattr(settings, "SUPABASE_JWT_SECRET", TEST_JWT_SECRET)
    monkeypatch.setattr(settings, "SUPABASE_URL", TEST_SUPABASE_URL)

    payload = {
        "section_id": "SEC_INFLOW",
        "alert_type": "HIGH_SURGE",
        "message": "Test alert authorization",
        "severity": "HIGH",
    }

    # Seed an alert as municipality for resolve checks
    seed_resp = municipal_client.post("/api/v1/alerts", json=payload)
    assert seed_resp.status_code == 201
    alert_id = seed_resp.json()["alert_id"]

    # Public GET remains 200 without Authorization header
    assert client.get("/api/v1/alerts").status_code == 200

    # Anonymous -> 401
    assert client.post("/api/v1/alerts", json=payload).status_code == 401
    assert client.post(f"/api/v1/alerts/{alert_id}/resolve").status_code == 401

    # Citizen & Worker -> 403
    for denied_role in ("citizen", "worker"):
        token = create_test_token(role=denied_role, subject=f"test-{denied_role}")
        hdrs = {"Authorization": f"Bearer {token}"}
        assert client.post("/api/v1/alerts", json=payload, headers=hdrs).status_code == 403
        assert client.post(f"/api/v1/alerts/{alert_id}/resolve", headers=hdrs).status_code == 403

    # Admin -> 201 / 200
    admin_create = admin_client.post("/api/v1/alerts", json=payload)
    assert admin_create.status_code == 201
    admin_alert_id = admin_create.json()["alert_id"]
    assert admin_client.post(f"/api/v1/alerts/{admin_alert_id}/resolve").status_code == 200

    # Service role -> 201 / 200
    svc_token = jwt.encode(
        {
            "sub": "svc-backend",
            "aud": "authenticated",
            "exp": int(time.time()) + 3600,
            "iss": f"{TEST_SUPABASE_URL}/auth/v1",
            "role": "service_role",
        },
        TEST_JWT_SECRET,
        algorithm="HS256",
    )
    svc_hdrs = {"Authorization": f"Bearer {svc_token}"}
    svc_create = client.post("/api/v1/alerts", json=payload, headers=svc_hdrs)
    assert svc_create.status_code == 201
    svc_alert_id = svc_create.json()["alert_id"]
    assert client.post(f"/api/v1/alerts/{svc_alert_id}/resolve", headers=svc_hdrs).status_code == 200


def test_alert_mutations_fail_closed_when_auth_disabled(client: TestClient, monkeypatch):
    monkeypatch.setattr(settings, "SUPABASE_AUTH_ENABLED", False)
    payload = {
        "section_id": "SEC_INFLOW",
        "alert_type": "HIGH_SURGE",
        "message": "Fail-closed check",
        "severity": "HIGH",
    }
    assert client.post("/api/v1/alerts", json=payload).status_code == 503
    assert client.post("/api/v1/alerts/ALT-0001/resolve").status_code == 503
