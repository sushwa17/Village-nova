import pytest
from httpx import ASGITransport, AsyncClient

from app.agents.dispatcher import dispatcher
from app.main import app
from app.services.bulletin_ai import summarize_government_order

VILLAGE_ID = "3fa85f64-5717-4562-b3fc-2c963f66afa6"


@pytest.mark.asyncio
async def test_week15_singular_village_updates_category_filtering():
    """
    Team B Week 15: GET /v1/village/updates returns verified notices with category filters
    across panchayat, agriculture, education, health, and emergency alerts.
    """
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        all_resp = await client.get(f"/v1/village/updates?village_id={VILLAGE_ID}&verified_only=true")
        assert all_resp.status_code == 200
        all_items = all_resp.json()["data"]
        categories = {item["category"] for item in all_items}
        assert {"panchayat", "agriculture", "education", "health"}.issubset(categories)

        edu_resp = await client.get(f"/v1/village/updates?village_id={VILLAGE_ID}&category=education")
        assert edu_resp.status_code == 200
        edu_items = edu_resp.json()["data"]
        assert len(edu_items) >= 1
        assert all(i["category"] == "education" for i in edu_items)

        emg_resp = await client.get(f"/v1/village/updates?village_id={VILLAGE_ID}&category=emergency")
        assert emg_resp.status_code == 200
        emg_items = emg_resp.json()["data"]
        assert len(emg_items) >= 1
        assert all(i["is_emergency"] is True for i in emg_items)


@pytest.mark.asyncio
async def test_week15_post_emergency_triggers_realtime_dispatch():
    """
    Team B + D Week 15: Publishing an emergency update activates Supabase Realtime dispatch metadata
    and /v1/village/alerts/realtime-status telemetry.
    """
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        payload = {
            "title": "🚨 Canal Gate Release Alert",
            "content": "Kotepally project spillway gates open tonight at 11 PM. Move pump sets away from stream banks before 9 PM.",
            "category": "emergency",
            "is_emergency": True,
            "author_name": "Irrigation Tahsildar",
            "author_role": "Revenue & Disaster Cell",
        }
        post_resp = await client.post(f"/v1/village/updates?village_id={VILLAGE_ID}", json=payload)
        assert post_resp.status_code == 201
        created = post_resp.json()["data"]
        assert created["push_dispatched"] is True
        assert f"village_id=eq.{VILLAGE_ID}" in created["push_channel"]

        dispatch_resp = await client.post(
            f"/v1/village/updates/{created['id']}/emergency-dispatch?village_id={VILLAGE_ID}"
        )
        assert dispatch_resp.status_code == 200
        receipt = dispatch_resp.json()["data"]
        assert receipt["priority"] == "CRITICAL"
        assert receipt["estimated_residents_reached"] > 0

        rt_resp = await client.get(f"/v1/village/alerts/realtime-status?village_id={VILLAGE_ID}")
        assert rt_resp.status_code == 200
        rt_data = rt_resp.json()["data"]
        assert rt_data["subscription_status"] == "ACTIVE"
        assert rt_data["supabase_table"] == "village_updates"
        assert rt_data["active_emergencies_count"] >= 2


@pytest.mark.asyncio
async def test_week15_ai_panchayat_order_summarizer():
    """
    Team C Week 15: AI Summarizer converts verbose Panchayat GOs into concise Telugu/English digests
    with action bullets, required documents, and deadline extraction.
    """
    long_go = (
        "Vide G.O.Ms.No. 42 Agriculture & Cooperation Dept, marginal farmers cultivating soybean or cotton "
        "under Rythu Bharosa Kendra Ananthagiri are eligible for 50% subsidized micronutrient kits. "
        "Applicants must carry original Pattadar Passbook, Aadhaar Card, and Bank Passbook copies "
        "for biometric verification before Friday 5 PM."
    )
    te_summary = summarize_government_order(
        title="Telangana RBK Subsidized Micronutrient Kit Distribution GO-42",
        content=long_go,
        category="agriculture",
        language="te",
    )
    assert te_summary.language == "te"
    assert "రైతు" in te_summary.localized_summary
    assert "Pattadar Passbook" in te_summary.required_documents
    assert "Aadhaar Card" in te_summary.required_documents
    assert te_summary.deadline_label is not None
    assert len(te_summary.key_action_bullets) >= 2

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        api_resp = await client.post(
            "/v1/village/updates/summarize",
            json={
                "title": "NSP Scholarship Deadline GO",
                "content": long_go,
                "category": "education",
                "language": "en",
            },
        )
        assert api_resp.status_code == 200
        assert api_resp.json()["data"]["summary_short"]

        bul_resp = await client.post(f"/v1/villages/{VILLAGE_ID}/bulletins/bul_002/summarize?language=te")
        assert bul_resp.status_code == 200
        assert bul_resp.json()["data"]["language"] == "te"


@pytest.mark.asyncio
async def test_week15_orchestrator_and_tool_dispatch_for_village_alerts():
    """
    Team C + B Week 15: Tool dispatcher & Ask VillageNova orchestrator expose live Panchayat
    bulletins and verified sources cleanly.
    """
    tool_res = await dispatcher.execute_tool("get_village_updates", {"category": "education", "language": "te"})
    assert tool_res.success is True
    assert tool_res.data["total_updates"] >= 1

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        ask_resp = await client.post(
            "/v1/ask",
            json={"message": "Are there any Gram Panchayat power notices or scholarship alerts?", "language": "en"},
        )
        assert ask_resp.status_code == 200
        ask_data = ask_resp.json()["data"]
        assert any(a["action_type"] == "view_bulletin" for a in ask_data["actions"])
        assert any(s["source_type"] == "panchayat_notice" for s in ask_data["sources"])

        act_resp = await client.post(
            "/v1/ask/action",
            json={"action_id": "vil_1", "action_type": "view_bulletin", "payload": {"category": "panchayat"}},
        )
        assert act_resp.status_code == 200
        assert act_resp.json()["data"]["action_status"] == "retrieved"
