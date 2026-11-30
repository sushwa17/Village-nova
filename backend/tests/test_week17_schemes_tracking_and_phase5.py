import uuid
import pytest
from httpx import ASGITransport, AsyncClient

from app.agents.dispatcher import dispatcher
from app.core.database import get_db
from app.core.security import AuthenticatedResident, get_current_user
from app.main import app

VILLAGE_ID = "3fa85f64-5717-4562-b3fc-2c963f66afa6"


def _set_test_user(user_id: str):
    async def _user():
        return AuthenticatedResident(user_id=user_id, phone="+919876543210", role="authenticated")

    async def _db():
        yield None

    app.dependency_overrides[get_current_user] = _user
    app.dependency_overrides[get_db] = _db


@pytest.mark.asyncio
async def test_week17_track_scheme_application_lifecycle_and_validation():
    """
    Team B Week 17: Verify POST /v1/schemes/{id}/track advances 5-stage application timelines,
    persists reference numbers, auto-bookmarks saved schemes, and rejects invalid states.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        # Track Rythu Bharosa at preparing_docs
        t1 = await client.post(
            "/v1/schemes/rythu_bharosa/track",
            json={
                "status": "preparing_docs",
                "submission_channel": "Ananthagiri RBK Counter",
                "notes": "Collecting updated Passbook copy",
            },
        )
        assert t1.status_code == 200
        d1 = t1.json()["data"]
        assert d1["scheme_code"] == "rythu_bharosa"
        assert d1["status"] == "preparing_docs"
        assert d1["progress_percent"] == 25
        assert len(d1["timeline_steps"]) == 5

        # Advance to submitted with MeeSeva/RBK reference ID
        t2 = await client.post(
            "/v1/schemes/rythu_bharosa/track",
            json={
                "status": "submitted",
                "reference_number": "TS-RBK-VKB-2026-9912",
                "notes": "Submitted with AEO verification slip",
            },
        )
        assert t2.status_code == 200
        d2 = t2.json()["data"]
        assert d2["status"] == "submitted"
        assert d2["progress_percent"] == 50
        assert d2["reference_number"] == "TS-RBK-VKB-2026-9912"

        # List tracked applications includes both default pm_kisan and newly tracked rythu_bharosa
        list_resp = await client.get("/v1/schemes/tracked")
        assert list_resp.status_code == 200
        tracked_codes = {a["scheme_code"] for a in list_resp.json()["data"]}
        assert {"pm_kisan", "rythu_bharosa"}.issubset(tracked_codes)

        # Auto-bookmarked in /v1/schemes/saved
        saved_resp = await client.get("/v1/schemes/saved")
        assert saved_resp.status_code == 200
        assert any(s["scheme_code"] == "rythu_bharosa" for s in saved_resp.json()["data"])

        # Validation: invalid status -> 400; unknown scheme -> 404
        bad_status = await client.post(
            "/v1/schemes/rythu_bharosa/track",
            json={"status": "unknown_stage"},
        )
        assert bad_status.status_code == 400

        not_found = await client.post(
            "/v1/schemes/nonexistent_scheme/track",
            json={"status": "submitted"},
        )
        assert not_found.status_code == 404


@pytest.mark.asyncio
async def test_week17_set_reminder_voice_script_and_notifications_inbox():
    """
    Team B + C Week 17: Verify POST /v1/schemes/{id}/reminders generates Telugu/Hindi/English
    voice reminder scripts, populates /v1/notifications inbox, supports mark-read & cancel,
    and updates GET /v1/home counts.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        rem_resp = await client.post(
            "/v1/schemes/pmfby/reminders",
            json={
                "days_before_deadline": 7,
                "channel": "push_and_voice",
                "language": "te",
                "custom_note": "Carry soybean sowing certificate",
            },
        )
        assert rem_resp.status_code == 201
        rem_data = rem_resp.json()["data"]
        assert rem_data["scheme_code"] == "pmfby"
        assert rem_data["language"] == "te"
        assert "నమస్కారం" in rem_data["voice_script"]
        assert "Carry soybean sowing certificate" in rem_data["voice_script_english"]

        # Listed under /v1/schemes/reminders
        rems_list = await client.get("/v1/schemes/reminders")
        assert rems_list.status_code == 200
        assert any(r["id"] == rem_data["id"] for r in rems_list.json()["data"])

        # Appears in /v1/notifications inbox
        inbox_resp = await client.get("/v1/notifications")
        assert inbox_resp.status_code == 200
        inbox = inbox_resp.json()["data"]
        assert inbox["unread_count"] >= 1
        assert inbox["upcoming_reminders_count"] >= 1
        first_notif_id = inbox["notifications"][0]["id"]

        # Home dashboard reflects tracked schemes and unread notifications
        home_resp = await client.get("/v1/home")
        assert home_resp.status_code == 200
        home_data = home_resp.json()["data"]
        assert home_data["tracked_schemes_count"] >= 1
        assert home_data["unread_notifications_count"] == inbox["unread_count"]

        # Mark single notification read then mark all read
        read_one = await client.patch(f"/v1/notifications/{first_notif_id}/read")
        assert read_one.status_code == 200
        assert read_one.json()["data"]["is_read"] is True

        read_all = await client.post("/v1/notifications/read-all")
        assert read_all.status_code == 200

        inbox_after = await client.get("/v1/notifications")
        assert inbox_after.json()["data"]["unread_count"] == 0

        # Cancel reminder cleanly
        del_resp = await client.delete(f"/v1/schemes/reminders/{rem_data['id']}")
        assert del_resp.status_code == 200
        assert del_resp.json()["data"]["status"] == "dismissed"


@pytest.mark.asyncio
async def test_week17_ai_voice_deadline_alerts_and_ask_orchestrator():
    """
    Team C Week 17: Verify AI deadline alert generator, specialist voice reminder tools,
    Ask VillageNova deadline/reminder intent, and POST /v1/ask/action execution.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    # 1. Direct AI tool execution
    rem_tool = await dispatcher.execute_tool(
        "schedule_scheme_deadline_reminder",
        {
            "scheme_code": "ts_micro_irrigation",
            "days_before_deadline": 14,
            "language": "hi",
            "user_id": user_id,
            "resident_name": "Ravi",
        },
    )
    assert rem_tool.success is True
    assert rem_tool.data["scheduled"] is True
    assert "नमस्ते" in rem_tool.data["voice_script"]

    digest_tool = await dispatcher.execute_tool(
        "generate_scheme_deadline_digest",
        {
            "user_id": user_id,
            "resident_name": "Ravi",
            "village": "Ananthagiri",
            "land_acres": 2.5,
            "crop_name": "Soybean",
            "language": "te",
            "within_days": 180,
        },
    )
    assert digest_tool.success is True
    assert digest_tool.data["generated_count"] >= 1
    assert "నమస్కారం" in digest_tool.data["voice_digest"]

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        # 2. HTTP AI deadline generator endpoint
        gen_resp = await client.post(
            "/v1/notifications/generate-deadline-alerts",
            json={"language": "en", "within_days": 180},
        )
        assert gen_resp.status_code == 200
        gen_data = gen_resp.json()["data"]
        assert gen_data["generated_count"] >= 1
        assert "Namaste" in gen_data["voice_digest"]

        # 3. Ask VillageNova deadline & voice reminder intent
        ask_resp = await client.post(
            "/v1/ask",
            json={"message": "Remind me of upcoming scheme deadlines and track my application", "language": "te"},
        )
        assert ask_resp.status_code == 200
        ask_data = ask_resp.json()["data"]
        action_types = {a["action_type"] for a in ask_data["actions"]}
        assert "set_reminder" in action_types
        assert "track_scheme" in action_types
        assert "Voice Reminder Script" in ask_data["why_advisory"]

        # 4. Execute set_reminder and track_scheme via /v1/ask/action
        act_rem = await client.post(
            "/v1/ask/action",
            json={
                "action_id": "rem_1",
                "action_type": "set_reminder",
                "payload": {"scheme_code": "rythu_bharosa", "days_before_deadline": 7, "language": "te"},
            },
        )
        assert act_rem.status_code == 200
        assert act_rem.json()["data"]["action_status"] == "scheduled"
        assert act_rem.json()["data"]["result_data"]["scheduled"] is True

        act_track = await client.post(
            "/v1/ask/action",
            json={
                "action_id": "track_1",
                "action_type": "track_scheme",
                "payload": {"scheme_code": "nmeo_oilseeds", "status": "submitted"},
            },
        )
        assert act_track.status_code == 200
        assert act_track.json()["data"]["action_status"] == "tracked"
        assert act_track.json()["data"]["result_data"]["scheme_code"] == "nmeo_oilseeds"


@pytest.mark.asyncio
async def test_phase5_end_to_end_community_feed_and_schemes_consolidation():
    """
    Team D Week 17 Phase 5 Consolidation Integration Test:
    Exercises Weeks 15, 16, and 17 together end-to-end:
    Community Feed + Emergency Realtime Dispatch + AI GO Digest ->
    Personalized 25-Scheme Eligibility + Checklist ->
    Application Tracker + Voice Deadline Reminder -> Home Dashboard sync.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        # Week 15: Community feed, category filtering, emergency publish & AI summarization
        feed_resp = await client.get(f"/v1/village/updates?village_id={VILLAGE_ID}&verified_only=true")
        assert feed_resp.status_code == 200
        assert len(feed_resp.json()["data"]) >= 4

        post_emg = await client.post(
            f"/v1/village/updates?village_id={VILLAGE_ID}",
            json={
                "title": "🚨 Phase 5 Integration Emergency: Heavy Storm Alert",
                "content": "Vikarabad collector advises securing harvested soybean bags before 8 PM tonight.",
                "category": "emergency",
                "is_emergency": True,
                "author_name": "Vikarabad Disaster Cell",
                "author_role": "District Collectorate",
            },
        )
        assert post_emg.status_code == 201
        assert post_emg.json()["data"]["push_dispatched"] is True

        rt_resp = await client.get(f"/v1/village/alerts/realtime-status?village_id={VILLAGE_ID}")
        assert rt_resp.status_code == 200
        assert rt_resp.json()["data"]["subscription_status"] == "ACTIVE"

        sum_resp = await client.post(
            "/v1/village/updates/summarize",
            json={
                "title": "RBK Scheme Camp Notice",
                "content": "Farmers must bring Pattadar Passbook and Aadhaar Card before Friday 5 PM for Rythu Bharosa verification.",
                "category": "agriculture",
                "language": "te",
            },
        )
        assert sum_resp.status_code == 200
        assert "Pattadar Passbook" in sum_resp.json()["data"]["required_documents"]

        # Week 16: Eligibility evaluation & checklist
        rec_resp = await client.get("/v1/schemes/recommended")
        assert rec_resp.status_code == 200
        assert rec_resp.json()["data"]["total_catalog_count"] == 25

        chk_resp = await client.patch(
            "/v1/schemes/pmfby/checklist",
            json={"document_name": "Aadhaar Card", "checked": True},
        )
        assert chk_resp.status_code == 200
        assert chk_resp.json()["data"]["documents_ready_count"] == 1

        # Week 17: Track application, set voice reminder, confirm unified Home + Inbox state
        trk_resp = await client.post(
            "/v1/schemes/pmfby/track",
            json={"status": "under_verification", "reference_number": "PMFBY-TS-2026-7721"},
        )
        assert trk_resp.status_code == 200
        assert trk_resp.json()["data"]["progress_percent"] == 75

        rem_resp = await client.post(
            "/v1/schemes/pmfby/reminders",
            json={"days_before_deadline": 5, "channel": "push_and_voice", "language": "te"},
        )
        assert rem_resp.status_code == 201

        home_resp = await client.get("/v1/home")
        assert home_resp.status_code == 200
        home_data = home_resp.json()["data"]
        assert home_data["scheme_matches_count"] >= 6
        assert home_data["tracked_schemes_count"] >= 2
        assert home_data["unread_notifications_count"] >= 3
