import pytest
import uuid
from httpx import AsyncClient, ASGITransport

from app.main import app
from app.core.security import get_current_user, AuthenticatedResident
from app.core.database import get_db
from app.services.mandi import get_agmarknet_mandi_prices, recommend_best_mandi_hub
from app.agents.tools import get_mandi_prices


def _isolated_client_overrides(user_id: str):
    async def _user():
        return AuthenticatedResident(user_id=user_id, phone="+919876543210", role="authenticated")

    async def _db():
        yield None

    app.dependency_overrides[get_current_user] = _user
    app.dependency_overrides[get_db] = _db


@pytest.mark.asyncio
async def test_golden_path_ask_log_progress_sync():
    """
    Week 14 Golden Path E2E:
    Farmer asks AI -> recommends check_soil -> farmer logs moisture activity ->
    Home progress bar increments -> My Farm timeline updates -> AI context reflects new state.
    """
    user_id = str(uuid.uuid4())
    _isolated_client_overrides(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        # 1. Initial Home state: 1/3 done (33%), act_1 (moisture check) pending
        home_before = await client.get("/v1/home")
        assert home_before.status_code == 200
        before_data = home_before.json()["data"]
        assert before_data["progress"]["completed"] == 1
        assert before_data["progress"]["total"] == 3
        assert before_data["progress"]["percentage"] == 33
        act_1_before = next(a for a in before_data["today_actions"] if a["id"] == "act_1")
        assert act_1_before["completed"] is False

        # 2. Ask AI what to do today -> recommends soil moisture check
        ask_before = await client.post("/v1/ask", json={"message": "What should I do on my farm today?", "language": "en"})
        assert ask_before.status_code == 200
        ask_before_data = ask_before.json()["data"]
        assert any(a["action_type"] == "check_soil" for a in ask_before_data["actions"])

        # 3. Farmer logs moisture check activity connected from Today's Action 'act_1'
        log_resp = await client.post(
            "/v1/farm/activities",
            json={
                "activity_type": "irrigation",
                "description": "Checked soil moisture across Soybean rows before 6 PM rain",
                "cost_incurred": 0.0,
                "task_id": "act_1",
            },
        )
        assert log_resp.status_code == 201
        assert log_resp.json()["data"]["activity_type"] == "irrigation"

        # 4. Home progress bar advances cleanly to 2/3 (66%) and act_1 is marked completed
        home_after = await client.get("/v1/home")
        assert home_after.status_code == 200
        after_data = home_after.json()["data"]
        assert after_data["progress"]["completed"] == 2
        assert after_data["progress"]["percentage"] == 66
        act_1_after = next(a for a in after_data["today_actions"] if a["id"] == "act_1")
        assert act_1_after["completed"] is True

        # 5. My Farm reflects the newly logged activity
        farm_resp = await client.get("/v1/farm/my-farm")
        assert farm_resp.status_code == 200
        farm_acts = farm_resp.json()["data"]["recent_activities"]
        assert any("Checked soil moisture" in a["description"] for a in farm_acts)

        # 6. Follow-up Ask AI query sees updated context instead of stale cached answer
        ask_after = await client.post("/v1/ask", json={"message": "What should I do on my farm today?", "language": "en"})
        assert ask_after.status_code == 200
        ask_after_data = ask_after.json()["data"]
        assert "66%" in ask_after_data["message"]
        assert not any(a["action_type"] == "check_soil" for a in ask_after_data["actions"])


@pytest.mark.asyncio
async def test_ask_action_card_syncs_home_and_farm():
    """
    Tapping an Ask VillageNova action card records farm activity and updates weekly progress.
    """
    user_id = str(uuid.uuid4())
    _isolated_client_overrides(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        action_resp = await client.post(
            "/v1/ask/action",
            json={
                "action_id": "act_1",
                "action_type": "check_soil",
                "notes": "Verified 4-inch topsoil moisture",
            },
        )
        assert action_resp.status_code == 200
        res_data = action_resp.json()["data"]
        assert "Recorded 'check_soil'" in res_data["feedback_message"]
        assert res_data["result_data"]["progress"]["completed"] == 2

        home_resp = await client.get("/v1/home")
        assert home_resp.status_code == 200
        assert home_resp.json()["data"]["progress"]["percentage"] == 66


@pytest.mark.asyncio
async def test_toggle_task_creates_farm_activity():
    """
    Toggling a pending Today's Action completed via PATCH /v1/tasks/{id}/toggle
    logs a matching activity in My Farm timeline and increments Home progress.
    """
    user_id = str(uuid.uuid4())
    _isolated_client_overrides(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        toggle_resp = await client.patch("/v1/tasks/act_2/toggle")
        assert toggle_resp.status_code == 200
        assert toggle_resp.json()["data"]["completed"] is True

        acts_resp = await client.get("/v1/farm/activities")
        assert acts_resp.status_code == 200
        assert any("Completed action" in a["description"] for a in acts_resp.json()["data"])


@pytest.mark.asyncio
async def test_agmarknet_mandi_arrivals_and_recommendation():
    """
    Week 14 AGMARKNET Mandi service, API endpoints, and AI tool payload verification.
    """
    prices = get_agmarknet_mandi_prices()
    assert len(prices) == 4
    soybean = next(p for p in prices if "Soybean" in p.commodity)
    assert soybean.arrivals_quintals == 2400
    assert soybean.weighbridge_status == "FAST_TRACK"
    assert soybean.msp_price == 4892.0

    rec = recommend_best_mandi_hub(commodity="Soybean", quantity_quintals=12.0)
    assert rec.recommended_market == "Vikarabad APMC"
    assert rec.estimated_net_realization > 0
    assert len(rec.hubs_compared) >= 3

    tool_data = get_mandi_prices(commodity="Cotton", market="Tandur")
    assert tool_data["modal_price_per_q"] == 7200
    assert tool_data["weighbridge_queue_mins"] > 0

    village_id = "3fa85f64-5717-4562-b3fc-2c963f66afa6"
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        rec_resp = await client.get(f"/v1/villages/{village_id}/mandi/recommend?commodity=Cotton&quantity_quintals=15")
        assert rec_resp.status_code == 200
        rec_json = rec_resp.json()["data"]
        assert rec_json["recommended_market"] == "Tandur APMC"
        assert rec_json["quantity_quintals"] == 15.0
        assert len(rec_json["hubs_compared"]) >= 2


@pytest.mark.asyncio
async def test_onboarding_custom_crop_syncs_golden_path():
    """
    Onboarding with a custom crop updates active_crop across Home, Farm, and Tasks.
    """
    user_id = str(uuid.uuid4())
    _isolated_client_overrides(user_id)

    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        onboard_resp = await client.post(
            "/v1/resident/onboarding",
            json={
                "full_name": "Lakshmi Narayana",
                "village_name": "Tandur",
                "preferred_language": "te",
                "roles": ["farmer"],
                "farm": {
                    "farm_name": "Black Cotton Plot",
                    "land_acres": 4.0,
                    "soil_type": "black",
                    "water_source": "borewell",
                    "main_crop": "Cotton",
                },
            },
        )
        assert onboard_resp.status_code == 201

        home_resp = await client.get("/v1/home")
        assert home_resp.status_code == 200
        home_data = home_resp.json()["data"]
        assert home_data["active_crop"] == "Cotton"
        assert "Lakshmi Narayana" in home_data["greeting"]

        farm_resp = await client.get("/v1/farm/my-farm")
        assert farm_resp.status_code == 200
        assert farm_resp.json()["data"]["crop"]["crop_name"] == "Cotton"
