"""
VillageNova Week 25 Production Launch, Gemini Quota Redundancy, Cloud Autoscaling,
Google Play Packaging & Village Supervisor Handover Tests.
"""

from fastapi.testclient import TestClient

from app.main import app
from app.services.ai_redundancy import GeminiQuotaAndRedundancyManager
from app.services.launch_ops import launch_ops_service


client = TestClient(app)
AUTH_HEADERS = {"Authorization": "Bearer dev-00000000-0000-0000-0000-000000000025"}


def test_week25_gemini_quota_governor_and_multi_model_failover_cascade():
    mgr = GeminiQuotaAndRedundancyManager(
        primary_model="gemini-3.8-flash",
        fallback_models=["gemini-2.5-flash", "gemini-2.0-flash"],
        daily_quota_limit=5,
        rpm_limit=10,
    )
    assert mgr.get_available_models() == [
        "gemini-3.8-flash",
        "gemini-2.5-flash",
        "gemini-2.0-flash",
    ]

    # Simulate primary model quota/429 failure -> automatically fails over to fallback_1
    mgr.record_failure("gemini-3.8-flash", "429_resource_exhausted", cooldown_seconds=60.0)
    available_after_fail = mgr.get_available_models()
    assert "gemini-3.8-flash" not in available_after_fail
    assert available_after_fail[0] == "gemini-2.5-flash"

    # Fallback succeeds and decrements remaining daily quota cleanly
    mgr.record_success("gemini-2.5-flash")
    status = mgr.get_status()
    assert status["requests_today"] == 1
    assert status["quota_remaining"] == 4
    assert status["redundancy_tiers"] == 4
    assert len(status["recent_failovers"]) == 1
    assert status["models_health"][0]["state"] == "cooldown"
    assert status["models_health"][1]["state"] == "healthy"
    assert status["models_health"][-1]["model"] == "regional-rule-engine"


def test_week25_all_production_launch_artifacts_present_and_live_ready():
    report = launch_ops_service.get_production_launch_report()
    assert report["overall_status"] == "live_ready"
    assert report["release_tag"] == "v1.0.0-live"
    assert report["artifacts_verified"] == report["artifacts_total"]
    assert report["artifacts_total"] >= 9
    assert report["mobile_release"]["application_id"] == "com.villagenova.app"
    assert report["mobile_release"]["release_tag"] == "v1.0.0-live"
    assert report["security_and_dr_summary"]["pen_test_score_pct"] == 100.0
    assert report["security_and_dr_summary"]["rls_coverage_pct"] == 100.0
    assert len(report["village_handovers"]) >= 6


def test_week25_production_launch_and_supervisor_handover_endpoints():
    resp = client.get("/v1/admin/production-launch", headers=AUTH_HEADERS)
    assert resp.status_code == 200
    data = resp.json()["data"]
    assert data["overall_status"] == "live_ready"
    assert data["release_tag"] == "v1.0.0-live"
    assert data["ai_redundancy"]["redundancy_tiers"] >= 4
    assert data["cloud_autoscaling"]["region"] == "asia-south1 (Mumbai)"

    # Issue a new audited zero-plaintext handover packet for a new village cluster
    issue_resp = client.post(
        "/v1/admin/handover/issue",
        json={
            "village_name": "Tandur Cluster",
            "district": "Vikarabad",
            "supervisor_role": "Mandal Extension Officer",
        },
        headers=AUTH_HEADERS,
    )
    assert issue_resp.status_code == 201
    packet = issue_resp.json()["data"]
    assert packet["ticket_id"].startswith("HANDOVER-TAN-")
    assert "Zero Plaintext Password" in packet["auth_method"]
    assert len(packet["credential_fingerprint"]) == 16
    assert packet["audit_id"].startswith("aud_")
