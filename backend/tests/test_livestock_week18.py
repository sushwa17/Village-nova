import uuid
import pytest
from httpx import ASGITransport, AsyncClient

from app.agents.dispatcher import dispatcher
from app.core.database import get_db
from app.core.security import AuthenticatedResident, get_current_user
from app.main import app
from app.models.livestock import LivestockProfile, LivestockRecord


def _set_test_user(user_id: str):
    async def _user():
        return AuthenticatedResident(user_id=user_id, phone="+919876543210", role="authenticated")

    async def _db():
        yield None

    app.dependency_overrides[get_current_user] = _user
    app.dependency_overrides[get_db] = _db


@pytest.mark.asyncio
async def test_week18_get_livestock_dashboard_seeded_herd_and_dairy_payout():
    """
    Team B Week 18: Verify GET /v1/livestock returns seeded demo herd (Lakshmi & Gauri),
    today/weekly milk totals, Vijaya Dairy cooperative payout, and sorted NADCP schedule.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.get("/v1/livestock")
        assert resp.status_code == 200
        data = resp.json()["data"]

        assert data["herd_size"] == 2
        assert data["milking_animals_count"] == 1
        assert data["today_total_milk_liters"] == pytest.approx(8.6, abs=0.01)
        assert data["weekly_milk_liters"] == pytest.approx(17.0, abs=0.01)
        assert data["estimated_daily_dairy_income_inr"] > 500
        assert data["vet_helpline"] == "1962"

        names = {a["animal_name"] for a in data["animals"]}
        assert {"Lakshmi", "Gauri"} <= names

        schedule = data["vaccination_schedule"]
        assert len(schedule) >= 8
        codes = {s["vaccine_code"] for s in schedule}
        assert {"fmd", "deworming", "hs", "bq"} <= codes
        # Schedule should be sorted ascending by days_until_due
        days = [s["days_until_due"] for s in schedule]
        assert days == sorted(days)


@pytest.mark.asyncio
async def test_week18_register_livestock_calf_goat_and_validation():
    """
    Team B Week 18: Verify POST /v1/livestock registers cattle calves (with Brucellosis S19),
    goats (with PPR & ET), auto-pushes a Telugu vaccination alert into /v1/notifications,
    and rejects invalid species.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        # 1. Register a 6-month cow calf -> should include Brucellosis S19
        calf_resp = await client.post(
            "/v1/livestock",
            json={
                "animal_name": "Nandini",
                "species": "cow",
                "breed": "Sahiwal",
                "age_months": 6,
                "weight_kg": 110.0,
                "lactation_stage": "calf",
                "notes": "Female calf ready for NADCP Brucellosis shot",
            },
        )
        assert calf_resp.status_code == 201
        calf_payload = calf_resp.json()["data"]
        calf = calf_payload["animal"]
        calf_sched = calf_payload["vaccination_schedule"]
        assert calf["animal_name"] == "Nandini"
        assert calf["tag_number"].startswith("IN-36-VKB-")
        calf_codes = {s["vaccine_code"] for s in calf_sched}
        assert {"fmd", "deworming", "hs", "bq", "brucellosis"} <= calf_codes

        # Verify single-animal schedule route
        v_resp = await client.get(f"/v1/livestock/{calf['id']}/vaccinations")
        assert v_resp.status_code == 200
        assert len(v_resp.json()["data"]) == len(calf_sched)

        # Verify auto-pushed livestock notification in Week 17 inbox
        notif_resp = await client.get("/v1/notifications")
        assert notif_resp.status_code == 200
        notifs = notif_resp.json()["data"]["notifications"]
        assert any(n["domain"] == "livestock" and "Nandini" in n["title"] for n in notifs)

        # 2. Register a goat -> should get PPR, deworming, ET schedule
        goat_resp = await client.post(
            "/v1/livestock",
            json={
                "animal_name": "Chinnu",
                "species": "goat",
                "breed": "Osmanabadi",
                "age_months": 18,
                "lactation_stage": "milking",
                "daily_milk_target_liters": 1.8,
            },
        )
        assert goat_resp.status_code == 201
        goat_codes = {s["vaccine_code"] for s in goat_resp.json()["data"]["vaccination_schedule"]}
        assert goat_codes == {"ppr", "deworming", "et"}

        # 3. Invalid species -> 400
        bad_resp = await client.post(
            "/v1/livestock",
            json={"animal_name": "Desert", "species": "camel"},
        )
        assert bad_resp.status_code == 400

        # 4. Unknown animal vaccinations -> 404
        missing_resp = await client.get("/v1/livestock/nonexistent-animal-id/vaccinations")
        assert missing_resp.status_code == 404


@pytest.mark.asyncio
async def test_week18_milk_yield_logging_and_home_dashboard_sync():
    """
    Team B Week 18: Verify POST /v1/livestock/milk-logs and /{id}/milk-logs calculate
    Vijaya Dairy payout and synchronize livestock_count / today_milk_liters / due_vaccinations_count
    into GET /v1/home.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        dash = (await client.get("/v1/livestock")).json()["data"]
        lakshmi_id = next(a["id"] for a in dash["animals"] if a["animal_name"] == "Lakshmi")

        # Log general milk yield (5.0 L @ 7.4% fat -> rate = 52 + 1.4*5 + 4 = 63/L -> ₹315)
        m1 = await client.post(
            "/v1/livestock/milk-logs",
            json={
                "livestock_id": lakshmi_id,
                "milk_liters": 5.0,
                "fat_percentage": 7.4,
                "milking_session": "morning",
                "notes": "Vijaya Dairy booth morning pour",
            },
        )
        assert m1.status_code == 201
        d1 = m1.json()["data"]
        assert d1["animal_name"] == "Lakshmi"
        assert d1["estimated_payout_inr"] == pytest.approx(315.0, abs=0.01)

        # Log animal-specific evening yield
        m2 = await client.post(
            f"/v1/livestock/{lakshmi_id}/milk-logs",
            json={
                "milk_liters": 3.0,
                "fat_percentage": 7.0,
                "milking_session": "evening",
            },
        )
        assert m2.status_code == 201

        # Invalid session rejected
        bad_m = await client.post(
            "/v1/livestock/milk-logs",
            json={"milk_liters": 2.0, "milking_session": "midnight"},
        )
        assert bad_m.status_code == 400

        # Home dashboard reflects updated totals (8.6 seeded + 5.0 + 3.0 = 16.6 L)
        home_resp = await client.get("/v1/home")
        assert home_resp.status_code == 200
        home_data = home_resp.json()["data"]
        assert home_data["livestock_count"] == 2
        assert home_data["today_milk_liters"] == pytest.approx(16.6, abs=0.01)
        assert home_data["due_vaccinations_count"] >= 2


@pytest.mark.asyncio
async def test_week18_vaccination_voice_reminders_and_record_advancement():
    """
    Team B Week 18: Verify Telugu & Hindi vaccination voice reminders deliver to /v1/notifications,
    and POST /v1/livestock/{id}/records advances next_due_date when completing a scheduled vaccine.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        dash = (await client.get("/v1/livestock")).json()["data"]
        lakshmi_id = next(a["id"] for a in dash["animals"] if a["animal_name"] == "Lakshmi")

        # 1. Trigger Telugu voice reminder for FMD
        rem_te = await client.post(
            f"/v1/livestock/{lakshmi_id}/vaccination-reminders",
            json={"vaccine_code": "fmd", "language": "te", "channel": "voice_and_push"},
        )
        assert rem_te.status_code == 201
        r_te = rem_te.json()["data"]
        assert r_te["vaccine_code"] == "fmd"
        assert "నమస్కారం" in r_te["voice_script"]
        assert "1962" in r_te["voice_script"]

        # 2. Trigger Hindi voice reminder for deworming
        rem_hi = await client.post(
            f"/v1/livestock/{lakshmi_id}/vaccination-reminders",
            json={"vaccine_code": "deworming", "language": "hi"},
        )
        assert rem_hi.status_code == 201
        assert "नमस्ते" in rem_hi.json()["data"]["voice_script"]

        # Verify both landed in GET /v1/notifications
        notifs = (await client.get("/v1/notifications")).json()["data"]["notifications"]
        notif_ids = {n["id"] for n in notifs}
        assert r_te["notification_id"] in notif_ids

        # 3. Mark FMD completed -> next_due_date advances ~180 days
        rec_resp = await client.post(
            f"/v1/livestock/{lakshmi_id}/records",
            json={
                "record_type": "vaccination",
                "title": "FMD NADCP Round Completed",
                "vaccine_code": "fmd",
                "vaccine_name": "FMD (Foot & Mouth Disease — NADCP)",
                "dose_notes": "Administered by Mandal Vet Assistant",
                "cost_inr": 0.0,
            },
        )
        assert rec_resp.status_code == 201
        assert rec_resp.json()["data"]["status"] == "completed"

        updated_sched = (await client.get(f"/v1/livestock/{lakshmi_id}/vaccinations")).json()["data"]
        fmd_item = next(s for s in updated_sched if s["vaccine_code"] == "fmd")
        assert fmd_item["days_until_due"] >= 179
        assert fmd_item["last_completed_date"] is not None


@pytest.mark.asyncio
async def test_week18_cattle_specialist_ai_tools_via_dispatcher():
    """
    Team C Week 18: Verify all 3 Cattle Specialist tools are registered in ToolDispatcher
    and enforce ICAR/DAHD pregnancy, ration, and 1962 veterinary safety rules.
    """
    # 1. Deworming tool — pregnant cow safety guardrail
    preg_res = await dispatcher.execute_tool(
        "get_deworming_schedule",
        {"species": "cow", "age_months": 30, "lactation_stage": "pregnant"},
    )
    assert preg_res.success is True
    assert "Fenbendazole" in preg_res.data["recommended_anthelmintic"]
    assert "Avoid Albendazole" in preg_res.data["pregnancy_safety_note"]

    # Deworming tool — young calf monthly schedule
    calf_res = await dispatcher.execute_tool(
        "get_deworming_schedule",
        {"species": "buffalo", "age_months": 3, "lactation_stage": "calf"},
    )
    assert calf_res.success is True
    assert calf_res.data["cadence_days"] == 30

    # 2. Seasonal feed guidance tool — summer vs monsoon
    summer_feed = await dispatcher.execute_tool(
        "get_seasonal_feed_guidance",
        {
            "species": "buffalo",
            "lactation_stage": "milking",
            "daily_milk_liters": 9.0,
            "season": "summer",
            "available_crop_residue": "Soybean",
        },
    )
    assert summer_feed.success is True
    ration = summer_feed.data["daily_ration"]
    assert ration["chaffed_green_fodder_kg"] == 22.0
    assert ration["clean_drinking_water_liters"] == 85
    assert ration["balanced_concentrate_mix_kg"] == pytest.approx(5.1, abs=0.01)
    assert "Soybean" in summer_feed.data["crop_residue_synergy"]

    # 3. Veterinary emergency contact tool — acute bloat triage + safety guardrail
    vet_res = await dispatcher.execute_tool(
        "get_veterinary_emergency_contact",
        {"village": "Ananthagiri", "district": "Vikarabad", "symptom": "severe bloat"},
    )
    assert vet_res.success is True
    assert vet_res.data["primary_helpline"] == "1962"
    assert "CRITICAL" in vet_res.data["urgency_level"]
    assert "oxytocin" in vet_res.data["safety_guardrail"].lower()


@pytest.mark.asyncio
async def test_week18_ask_cattle_orchestrator_and_action_card_execution():
    """
    Team C Week 18: Verify POST /v1/ask routes Cattle Specialist queries (emergency 1962,
    deworming/FMD, seasonal feed ration) with herd context, and POST /v1/ask/action executes
    cattle_deworming, cattle_feed, vet_emergency, and log_milk action cards.
    """
    user_id = str(uuid.uuid4())
    _set_test_user(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        # 1. Emergency bloat query -> 1962 triage + vet_emergency card
        ask_emerg = await client.post(
            "/v1/ask",
            json={"message": "My buffalo has severe bloat and swollen stomach, urgent vet help"},
        )
        assert ask_emerg.status_code == 200
        e_data = ask_emerg.json()["data"]
        assert "1962" in e_data["message"]
        assert any(a["action_type"] == "vet_emergency" for a in e_data["actions"])

        # 2. Deworming & FMD query -> mentions herd animal + cattle_deworming card
        ask_vac = await client.post(
            "/v1/ask",
            json={"message": "When is FMD vaccine and deworming due for my buffalo?"},
        )
        assert ask_vac.status_code == 200
        v_data = ask_vac.json()["data"]
        assert "Lakshmi" in v_data["message"] or "FMD" in v_data["message"]
        assert any(a["action_type"] == "cattle_deworming" for a in v_data["actions"])

        # 3. Seasonal dairy feed query -> balanced ration + cattle_feed & log_milk cards
        ask_feed = await client.post(
            "/v1/ask",
            json={"message": "Give seasonal cattle feed ration for my milking buffalo"},
        )
        assert ask_feed.status_code == 200
        f_data = ask_feed.json()["data"]
        action_types = {a["action_type"] for a in f_data["actions"]}
        assert "cattle_feed" in action_types
        assert "log_milk" in action_types

        # 4. Execute all 4 Cattle Specialist action cards via POST /v1/ask/action
        for act_type, payload in [
            ("cattle_deworming", {"species": "cow", "lactation_stage": "pregnant"}),
            ("cattle_feed", {"species": "buffalo", "daily_milk_liters": 9.0, "season": "monsoon_kharif"}),
            ("vet_emergency", {"village": "Ananthagiri", "district": "Vikarabad", "symptom": "mastitis"}),
            ("log_milk", {"milk_liters": 4.2, "milking_session": "morning", "fat_percentage": 7.2}),
        ]:
            act_resp = await client.post(
                "/v1/ask/action",
                json={"action_id": f"test-{act_type}", "action_type": act_type, "payload": payload},
            )
            assert act_resp.status_code == 200
            act_data = act_resp.json()["data"]
            assert act_data["action_type"] == act_type
            assert act_data["result_data"]


def test_week18_orm_models_schema_columns():
    """Team D Week 18: Verify SQLAlchemy models align with livestock_profiles & livestock_records SQL."""
    profile_cols = set(LivestockProfile.__table__.columns.keys())
    record_cols = set(LivestockRecord.__table__.columns.keys())

    assert {"id", "resident_id", "animal_name", "tag_number", "species", "breed", "age_months", "weight_kg", "lactation_stage", "daily_milk_target_liters", "health_status"} <= profile_cols
    assert {"id", "livestock_id", "resident_id", "record_type", "title", "milk_liters", "fat_percentage", "milking_session", "vaccine_code", "vaccine_name", "dose_notes", "cost_inr", "next_due_date", "status"} <= record_cols
