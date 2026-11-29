import uuid
import pytest
from httpx import ASGITransport, AsyncClient

from app.agents.dispatcher import dispatcher
from app.core.database import get_db
from app.core.security import AuthenticatedResident, get_current_user
from app.main import app
from app.schemas.scheme import ResidentEligibilityInput
from app.services.schemes import SCHEMES_CATALOG, get_recommended_schemes


def _set_test_user(user_id: str):
    async def _user():
        return AuthenticatedResident(user_id=user_id, phone="+919876543210", role="authenticated")

    async def _db():
        yield None

    app.dependency_overrides[get_current_user] = _user
    app.dependency_overrides[get_db] = _db


def test_week16_seeded_catalog_contains_25_schemes():
    """Team D Week 16: Verify 25 Central & State schemes across rural categories."""
    assert len(SCHEMES_CATALOG) == 25
    codes = {s["scheme_code"] for s in SCHEMES_CATALOG}
    assert {"pm_kisan", "rythu_bharosa", "pmfby", "kcc", "nsp_post_matric", "ts_epass"}.issubset(codes)
    levels = {s["government_level"] for s in SCHEMES_CATALOG}
    assert levels == {"central", "state"}


def test_week16_deterministic_land_ceiling_and_role_rules():
    """
    Team B + C Week 16: Deterministic Pydantic rule engine prevents hallucinated qualifications:
    - Small farmer (2.5 ac) qualifies directly for PM-KISAN (<= 5.0 ac ceiling).
    - Large farmer (8.5 ac) is deterministically excluded from PM-KISAN & MGNREGS <= 5.0 ac rules.
    - Student without verified income certificate gets 'potentially_eligible' until income is verified.
    """
    small_farmer = ResidentEligibilityInput(
        user_id="u_small",
        roles=["farmer"],
        land_acres=2.5,
        crop_name="Soybean",
        water_source="borewell",
        state="Telangana",
    )
    small_rec = get_recommended_schemes(small_farmer)
    small_eligible_codes = {s.scheme_code for s in small_rec.recommended if s.eligibility_status == "eligible"}
    assert "pm_kisan" in small_eligible_codes
    assert "rythu_bharosa" in small_eligible_codes
    assert "nsp_post_matric" not in {s.scheme_code for s in small_rec.recommended}

    large_farmer = ResidentEligibilityInput(
        user_id="u_large",
        roles=["farmer"],
        land_acres=8.5,
        crop_name="Cotton",
        water_source="borewell",
        state="Telangana",
    )
    large_rec = get_recommended_schemes(large_farmer)
    large_codes = {s.scheme_code for s in large_rec.recommended}
    assert "pm_kisan" not in large_codes  # Exceeds 5.0 acre ceiling
    assert "rythu_bharosa" in large_codes  # No 5-acre cap on Rythu Bharosa

    student_unverified = ResidentEligibilityInput(
        user_id="u_student_1",
        roles=["student"],
        land_acres=0.0,
        state="Telangana",
    )
    stu_rec = get_recommended_schemes(student_unverified)
    epass = next(s for s in stu_rec.recommended if s.scheme_code == "ts_epass")
    assert epass.eligibility_status == "potentially_eligible"

    student_verified = ResidentEligibilityInput(
        user_id="u_student_2",
        roles=["student"],
        land_acres=0.0,
        state="Telangana",
        annual_income_inr=140000,
    )
    stu_ver_rec = get_recommended_schemes(student_verified)
    epass_ver = next(s for s in stu_ver_rec.recommended if s.scheme_code == "ts_epass")
    assert epass_ver.eligibility_status == "eligible"


@pytest.mark.asyncio
async def test_week16_schemes_api_recommended_explore_save_and_checklist():
    """Team A + B Week 16: Verify /v1/schemes/recommended, /v1/schemes, /save, and /checklist."""
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        rec_resp = await client.get("/v1/schemes/recommended")
        assert rec_resp.status_code == 200
        rec_data = rec_resp.json()["data"]
        assert rec_data["total_catalog_count"] == 25
        assert rec_data["eligible_count"] >= 6
        assert any(s["scheme_code"] == "pm_kisan" for s in rec_data["recommended"])

        all_resp = await client.get("/v1/schemes")
        assert all_resp.status_code == 200
        assert len(all_resp.json()["data"]) == 25

        edu_resp = await client.get("/v1/schemes?category=education")
        assert edu_resp.status_code == 200
        edu_items = edu_resp.json()["data"]
        assert len(edu_items) == 4
        assert all(i["category"] == "education" for i in edu_items)

        save_resp = await client.post("/v1/schemes/rythu_bharosa/save")
        assert save_resp.status_code == 200
        assert save_resp.json()["data"]["is_saved"] is True

        saved_resp = await client.get("/v1/schemes/saved")
        assert saved_resp.status_code == 200
        saved_codes = {s["scheme_code"] for s in saved_resp.json()["data"]}
        assert "rythu_bharosa" in saved_codes

        chk_resp = await client.patch(
            "/v1/schemes/rythu_bharosa/checklist",
            json={"document_name": "Aadhaar Card", "checked": True},
        )
        assert chk_resp.status_code == 200
        chk_data = chk_resp.json()["data"]
        assert "Aadhaar Card" in chk_data["checked_documents"]
        assert chk_data["documents_ready_count"] == 1


@pytest.mark.asyncio
async def test_week16_ai_scheme_matcher_tool_and_ask_orchestrator():
    """Team C Week 16: Verify Scheme Matcher AI tool & Ask orchestrator Why + Docs output."""
    tool_res = await dispatcher.execute_tool(
        "check_scheme_eligibility",
        {"land_acres": 2.5, "crop_name": "Soybean", "village": "Ananthagiri"},
    )
    assert tool_res.success is True
    assert tool_res.data["catalog_size"] == 25
    assert tool_res.data["total_eligible_schemes"] >= 6

    user_id = str(uuid.uuid4())
    _set_test_user(user_id)
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        ask_resp = await client.post(
            "/v1/ask",
            json={"message": "Which government schemes and subsidies match my farm?", "language": "en"},
        )
        assert ask_resp.status_code == 200
        data = ask_resp.json()["data"]
        assert "Direct Eligible" in data["message"]
        assert "Why matched:" in data["why_advisory"]
        assert any(a["action_type"] == "check_scheme" for a in data["actions"])
