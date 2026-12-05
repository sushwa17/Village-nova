"""
VillageNova Week 22 Integration & Unit Tests:
Supervisor Admin Portal CMS APIs (Bulletins Moderation & Broadcasts, Schemes CMS Publisher),
Semantic Cache Admin Flush, and Full 29-Table Database Index & Supabase RLS Security Audit.
"""

import uuid

import pytest
from httpx import ASGITransport, AsyncClient

from app.api.v1.village import _DEMO_BULLETINS
from app.main import app
from app.services.db_audit import run_migration_index_and_rls_audit
from app.services.schemes import SCHEMES_CATALOG

HEADERS = {"Authorization": "Bearer demo-token-week22-supervisor"}


def test_week22_db_index_and_rls_audit_achieves_100_percent_compliance():
    report = run_migration_index_and_rls_audit()
    assert report["migrations_scanned"] >= 9
    assert report["total_tables"] >= 28
    assert report["total_indexes"] >= 30
    assert report["rls_coverage_pct"] == 100.0, f"Tables missing RLS: {[t for t in report['tables'] if not t['rls_enabled']]}"
    assert report["policy_coverage_pct"] == 100.0, f"Tables missing Policy: {[t for t in report['tables'] if t['policy_count'] == 0]}"
    assert report["index_coverage_pct"] == 100.0, f"Tables missing Index: {[t for t in report['tables'] if t['index_count'] == 0]}"
    assert report["overall_status"] == "pass"


@pytest.mark.asyncio
async def test_supervisor_bulletin_cms_publish_list_and_verify():
    initial_count = len(_DEMO_BULLETINS)
    transport = ASGITransport(app=app)
    try:
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            # 1. List bulletins
            r_list = await client.get("/v1/admin/bulletins", headers=HEADERS)
            assert r_list.status_code == 200
            assert len(r_list.json()["data"]) == initial_count

            # 2. Publish verified Emergency Gram Panchayat broadcast
            r_pub = await client.post(
                "/v1/admin/bulletins",
                headers=HEADERS,
                json={
                    "title": "🚨 Heavy Rainfall Canal Advisory (Ananthagiri)",
                    "content": "Irrigation gates open at 6 PM; move harvested soybean bags to covered shed immediately.",
                    "category": "emergency",
                    "is_emergency": True,
                    "author_name": "Vikarabad District Collectorate",
                    "author_role": "District Disaster Supervisor",
                },
            )
            assert r_pub.status_code == 201
            pub = r_pub.json()["data"]
            assert pub["is_verified"] is True
            assert pub["is_emergency"] is True
            new_id = pub["id"]

            # 3. Verify toggle & audit trail
            r_ver = await client.post(
                f"/v1/admin/bulletins/{new_id}/verify",
                headers=HEADERS,
                json={"verified": True, "supervisor_notes": "Broadcast approved via Week 22 Portal"},
            )
            assert r_ver.status_code == 200
            assert r_ver.json()["data"]["is_verified"] is True
    finally:
        # Clean up test-inserted bulletin so downstream tests see pristine fixture state
        _DEMO_BULLETINS[:] = [b for b in _DEMO_BULLETINS if not str(b.get("id", "")).startswith("bul_sup_")]


@pytest.mark.asyncio
async def test_supervisor_scheme_cms_cache_flush_and_db_audit_endpoint():
    test_code = f"ts_solar_pump_cms_{uuid.uuid4().hex[:6]}"
    transport = ASGITransport(app=app)
    try:
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            # 1. List Schemes CMS
            r_list = await client.get("/v1/admin/schemes", headers=HEADERS)
            assert r_list.status_code == 200
            assert len(r_list.json()["data"]) >= 25

            # 2. Publish a new scheme via CMS
            r_add = await client.post(
                "/v1/admin/schemes",
                headers=HEADERS,
                json={
                    "scheme_code": test_code,
                    "title": "Telangana Solar Micro-Irrigation Feeder Subsidy",
                    "department": "TSREDCO & Dept of Agriculture",
                    "category": "irrigation",
                    "government_level": "state",
                    "state": "Telangana",
                    "benefit_summary": "80% subsidy on 3HP solar agricultural water pump",
                    "estimated_annual_value_inr": 140000,
                    "description": "Supports small farmers in Vikarabad with clean solar borewell irrigation.",
                    "target_roles": ["farmer"],
                    "official_portal_url": "https://tsredco.telangana.gov.in",
                },
            )
            assert r_add.status_code == 201
            assert r_add.json()["data"]["scheme_code"] == test_code

            # 3. Duplicate scheme code cleanly returns 409 Conflict
            r_dup = await client.post(
                "/v1/admin/schemes",
                headers=HEADERS,
                json={
                    "scheme_code": test_code,
                    "title": "Duplicate Test Scheme",
                    "department": "TSREDCO",
                    "benefit_summary": "Duplicate test",
                    "description": "Duplicate test description for validation.",
                },
            )
            assert r_dup.status_code == 409

            # 4. Flush semantic cache cleanly
            r_flush = await client.post("/v1/admin/cache/flush", headers=HEADERS)
            assert r_flush.status_code == 200
            assert r_flush.json()["data"]["cache_stats_after"]["total_entries"] == 0

            # 5. Live DB Index & RLS Audit Endpoint + Overview integration
            r_audit = await client.get("/v1/admin/db-index-audit", headers=HEADERS)
            assert r_audit.status_code == 200
            audit_data = r_audit.json()["data"]
            assert audit_data["overall_status"] == "pass"
            assert audit_data["rls_coverage_pct"] == 100.0
            assert audit_data["index_coverage_pct"] == 100.0

            r_ov = await client.get("/v1/admin/overview", headers=HEADERS)
            assert r_ov.status_code == 200
            assert r_ov.json()["data"]["db_index_audit_summary"]["overall_status"] == "pass"
    finally:
        # Restore exact 25-scheme baseline so other Week 16/21 tests remain invariant
        SCHEMES_CATALOG[:] = [s for s in SCHEMES_CATALOG if s["scheme_code"] != test_code]
