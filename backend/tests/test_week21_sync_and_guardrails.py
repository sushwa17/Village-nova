"""
VillageNova Week 21 Integration & Unit Tests:
Offline-First Batch Sync Ingestion (POST /v1/sync/batch & idempotency deduplication),
AI Hallucination Guardrails (vet/pesticide/scheme/URL safety), Supervisor Admin APIs,
and Week 21 Supabase RLS Migration Verification.
"""

import os
import uuid

import pytest
from httpx import ASGITransport, AsyncClient

from app.agents.guardrails import HallucinationGuardrailEngine, is_trusted_source_url
from app.agents.orchestrator import AskResponsePayload, SourceCitation
from app.api.v1.village import _DEMO_BULLETINS
from app.main import app


def _headers(tag: str) -> dict:
    return {"Authorization": f"Bearer demo-token-week21-{tag}"}


def test_week21_supabase_migration_exists_with_rls_and_indexes():
    migration_path = os.path.abspath(
        os.path.join(
            os.path.dirname(__file__),
            "..",
            "..",
            "supabase",
            "migrations",
            "20261229000000_week21_offline_sync_and_audit.sql",
        )
    )
    assert os.path.exists(migration_path), f"Missing Week 21 migration at {migration_path}"
    with open(migration_path, "r", encoding="utf-8") as f:
        sql = f.read()
    for token in [
        "sync_idempotency_ledger",
        "ai_guardrail_audit_logs",
        "admin_audit_logs",
        "idx_sync_ledger_resident_applied",
        "ENABLE ROW LEVEL SECURITY",
        "auth.uid() = resident_id",
    ]:
        assert token in sql


def test_ai_hallucination_guardrail_blocks_unsafe_vet_pesticide_and_untrusted_urls():
    engine = HallucinationGuardrailEngine()

    # 1. URL whitelist verification
    assert is_trusted_source_url("https://scholarships.gov.in") is True
    assert is_trusted_source_url("https://pjtsau.edu.in/advisory") is True
    assert is_trusted_source_url("https://random-fake-scam-site.xyz/free-cash") is False

    # 2. Blocks unsafe veterinary oxytocin recommendation
    unsafe_vet = AskResponsePayload(
        message="You can inject oxytocin for milk letdown in buffaloes every morning.",
        sources=[],
    )
    out_vet = engine.validate_response("increase buffalo milk fast", unsafe_vet)
    assert "1962" in out_vet.message
    assert "Safety Guardrail" in out_vet.message

    # 3. Sanitizes banned Class-Ia pesticide & strips fabricated external URL
    unsafe_pest = AskResponsePayload(
        message="Spray monocrotophos heavily and get 100% guaranteed approval on this site.",
        sources=[
            SourceCitation(
                title="Official PJTSAU Advisory",
                source_type="university_advisory",
                timestamp="2026",
                url="https://pjtsau.edu.in",
            ),
            SourceCitation(
                title="Unverified Fake Portal",
                source_type="govt_gazette",
                timestamp="2026",
                url="https://fake-subsidy-scam.example.com/claim",
            ),
        ],
    )
    out_pest = engine.validate_response("soybean pest spray", unsafe_pest)
    assert "monocrotophos" not in out_pest.message.lower()
    assert "verification" in out_pest.message.lower()
    assert len(out_pest.sources) == 1
    assert out_pest.sources[0].url == "https://pjtsau.edu.in"

    report = engine.get_audit_report()
    assert report["total_responses_audited"] == 2
    assert report["blocked_count"] == 1
    assert report["sanitized_count"] == 1


@pytest.mark.asyncio
async def test_offline_sync_batch_idempotency_and_multi_domain_replay():
    headers = _headers(f"sync-{uuid.uuid4().hex[:6]}")
    m1 = f"mut-farm-{uuid.uuid4().hex[:8]}"
    m2 = f"mut-milk-{uuid.uuid4().hex[:8]}"
    m3 = f"mut-edu-{uuid.uuid4().hex[:8]}"
    m4 = f"mut-bm-{uuid.uuid4().hex[:8]}"

    batch_payload = {
        "device_id": "android-rural-offline-01",
        "mutations": [
            {
                "client_mutation_id": m1,
                "mutation_type": "farm_activity",
                "payload": {
                    "activity_type": "irrigation",
                    "description": "Offline drip check on West field",
                    "cost_incurred": 250.0,
                    "crop_name": "Soybean",
                },
            },
            {
                "client_mutation_id": m2,
                "mutation_type": "milk_log",
                "payload": {
                    "milk_liters": 4.8,
                    "fat_percentage": 7.3,
                    "milking_session": "morning",
                    "notes": "Offline morning dairy pour",
                },
            },
            {
                "client_mutation_id": m3,
                "mutation_type": "milestone_toggle",
                "payload": {"milestone_id": "ms_polycet_syllabus"},
            },
            {
                "client_mutation_id": m4,
                "mutation_type": "scholarship_bookmark",
                "payload": {"scholarship_code": "pm_yasasvi"},
            },
        ],
    }

    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        # 1. First Batch Sync -> all 4 applied
        r1 = await client.post("/v1/sync/batch", headers=headers, json=batch_payload)
        assert r1.status_code == 200
        d1 = r1.json()["data"]
        assert d1["processed_count"] == 4
        assert d1["applied_count"] == 4
        assert d1["duplicate_count"] == 0
        assert d1["failed_count"] == 0
        assert d1["refreshed_summary"]["today_milk_liters"] >= 13.0
        assert d1["refreshed_summary"]["completed_study_milestones"] >= 2

        # 2. Replay exact same batch (simulating flaky rural network retry) -> 0 duplicates applied!
        r2 = await client.post("/v1/sync/batch", headers=headers, json=batch_payload)
        assert r2.status_code == 200
        d2 = r2.json()["data"]
        assert d2["applied_count"] == 0
        assert d2["duplicate_count"] == 4
        assert all(item["status"] == "duplicate_skipped" for item in d2["results"])
        assert d2["refreshed_summary"]["today_milk_liters"] == d1["refreshed_summary"]["today_milk_liters"]

        # 3. Invalid mutation type handled gracefully per item without failing batch
        bad_batch = await client.post(
            "/v1/sync/batch",
            headers=headers,
            json={
                "device_id": "android-rural-offline-01",
                "mutations": [
                    {
                        "client_mutation_id": f"mut-bad-{uuid.uuid4().hex[:6]}",
                        "mutation_type": "unknown_type",
                        "payload": {},
                    }
                ],
            },
        )
        assert bad_batch.status_code == 200
        assert bad_batch.json()["data"]["failed_count"] == 1

        # 4. Sync Status Ledger Endpoint
        st = await client.get("/v1/sync/status", headers=headers)
        assert st.status_code == 200
        st_data = st.json()["data"]
        assert st_data["total_synced_mutations"] == 4
        assert st_data["total_batches_processed"] == 3
        assert st_data["last_synced_at"] is not None


@pytest.mark.asyncio
async def test_supervisor_admin_overview_guardrails_and_bulletin_verification():
    headers = _headers("admin-sup")
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        # Run an Ask query first so live guardrail audit counter increments
        ask_r = await client.post(
            "/v1/ask",
            headers=headers,
            json={"message": "What should I do on my soybean farm today?", "language": "en"},
        )
        assert ask_r.status_code == 200

        # 1. Supervisor Admin Overview Telemetry
        ov = await client.get("/v1/admin/overview", headers=headers)
        assert ov.status_code == 200
        ov_data = ov.json()["data"]
        assert ov_data["platform_status"] == "healthy"
        assert ov_data["schemes_catalog_count"] == 25
        assert "offline_sync" in ov_data
        assert "voice_pipeline" in ov_data
        assert "ai_guardrails" in ov_data

        # 2. AI Guardrails Audit Report Endpoint
        gr = await client.get("/v1/admin/guardrails", headers=headers)
        assert gr.status_code == 200
        assert gr.json()["data"]["total_responses_audited"] >= 1
        assert gr.json()["data"]["safety_pass_rate_pct"] > 0

        # 3. Verify Village Bulletin with Supervisor Audit Log
        first_id = str(_DEMO_BULLETINS[0]["id"])
        ver = await client.post(
            f"/v1/admin/bulletins/{first_id}/verify",
            headers=headers,
            json={"verified": True, "supervisor_notes": "Confirmed with Mandal Office GO #42"},
        )
        assert ver.status_code == 200
        ver_data = ver.json()["data"]
        assert ver_data["is_verified"] is True
        assert ver_data["bulletin_id"] == first_id
