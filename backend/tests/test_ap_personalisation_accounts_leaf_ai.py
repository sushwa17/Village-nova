"""
Comprehensive tests for Andhra Pradesh 26-District Village Directory,
Per-Member Accounts & Signed-JWT Personalisation, Live Weather Parsing,
Visual Pixel Leaf Doctor, Distinct AP-Trained AI Responses, and English-First Voice.
"""

import base64
import io
import pytest
from httpx import ASGITransport, AsyncClient
from PIL import Image

from app.main import app


def _make_solid_leaf_png_b64(rgb: tuple[int, int, int]) -> str:
    img = Image.new("RGB", (64, 64), color=rgb)
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return base64.b64encode(buf.getvalue()).decode("ascii")


@pytest.mark.asyncio
async def test_all_26_andhra_pradesh_districts_and_villages_api():
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        d_resp = await client.get("/v1/villages/districts")
        assert d_resp.status_code == 200
        districts = d_resp.json()["data"]
        assert len(districts) == 26
        district_names = {d["district"] for d in districts}
        for must_have in (
            "Guntur",
            "Visakhapatnam",
            "Tirupati",
            "Anantapur",
            "Kurnool",
            "East Godavari",
            "West Godavari",
            "Dr. B.R. Ambedkar Konaseema",
            "YSR Kadapa",
            "Srikakulam",
            "NTR",
            "Palnadu",
        ):
            assert must_have in district_names

        # Filter villages by AP district
        guntur_resp = await client.get("/v1/villages?district=Guntur")
        assert guntur_resp.status_code == 200
        guntur_villages = guntur_resp.json()["data"]
        assert any(v["name"] == "Tenali" and v["state"] == "Andhra Pradesh" for v in guntur_villages)
        assert guntur_villages[0]["latitude"] is not None
        assert guntur_villages[0]["longitude"] is not None


@pytest.mark.asyncio
async def test_per_member_accounts_isolated_personalisation_and_profile_edit():
    from app.core.security import get_current_user

    prev_override = app.dependency_overrides.pop(get_current_user, None)
    try:
        await _run_per_member_isolation_assertions()
    finally:
        if prev_override is not None:
            app.dependency_overrides[get_current_user] = prev_override


async def _run_per_member_isolation_assertions():
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        # 1. Member A registers in Tenali, Guntur (Chilli)
        reg_a = await client.post(
            "/v1/auth/register",
            json={
                "full_name": "Srinivas Rao",
                "phone_number": "9988776655",
                "email": "srinivas.tenali@example.com",
                "password": "StrongPassword123",
                "district": "Guntur",
                "village_name": "Tenali",
                "primary_crop": "Chilli",
                "land_acres": 4.0,
                "preferred_language": "en",
            },
        )
        assert reg_a.status_code == 201
        data_a = reg_a.json()["data"]
        token_a = data_a["access_token"]
        assert data_a["user"]["village_name"] == "Tenali"
        assert data_a["user"]["district"] == "Guntur"
        assert data_a["user"]["preferred_language"] == "en"

        # 2. Member B registers in Madanapalle, Annamayya (Tomato)
        reg_b = await client.post(
            "/v1/auth/register",
            json={
                "full_name": "Padma Devi",
                "phone_number": "9876501234",
                "password": "StrongPassword456",
                "district": "Annamayya",
                "village_name": "Madanapalle",
                "primary_crop": "Tomato",
                "land_acres": 3.0,
                "preferred_language": "en",
            },
        )
        assert reg_b.status_code == 201
        data_b = reg_b.json()["data"]
        token_b = data_b["access_token"]
        assert data_a["user"]["id"] != data_b["user"]["id"]

        # 3. Verify Home Dashboard is genuinely personalized per member
        home_a = await client.get("/v1/home", headers={"Authorization": f"Bearer {token_a}"})
        home_b = await client.get("/v1/home", headers={"Authorization": f"Bearer {token_b}"})
        assert home_a.status_code == 200 and home_b.status_code == 200
        ha = home_a.json()["data"]
        hb = home_b.json()["data"]
        assert "Srinivas" in ha["greeting"]
        assert ha["village_name"] == "Tenali"
        assert ha["active_crop"] == "Chilli"
        assert "Padma" in hb["greeting"]
        assert hb["village_name"] == "Madanapalle"
        assert hb["active_crop"] == "Tomato"

        # 4. Update Member A's Personal Info (move to Bhimavaram, West Godavari, Paddy)
        upd_a = await client.put(
            "/v1/auth/profile",
            headers={"Authorization": f"Bearer {token_a}"},
            json={
                "district": "West Godavari",
                "village_name": "Bhimavaram",
                "primary_crop": "Paddy",
                "land_acres": 5.5,
            },
        )
        assert upd_a.status_code == 200
        new_token_a = upd_a.json()["data"]["access_token"]
        home_a2 = await client.get("/v1/home", headers={"Authorization": f"Bearer {new_token_a}"})
        assert home_a2.json()["data"]["village_name"] == "Bhimavaram"
        assert home_a2.json()["data"]["district"] == "West Godavari"
        assert home_a2.json()["data"]["active_crop"] == "Paddy"

        # 5. Password login verification
        login_ok = await client.post(
            "/v1/auth/login",
            json={"identifier": "srinivas.tenali@example.com", "password": "StrongPassword123"},
        )
        assert login_ok.status_code == 200
        login_bad = await client.post(
            "/v1/auth/login",
            json={"identifier": "srinivas.tenali@example.com", "password": "wrong"},
        )
        assert login_bad.status_code == 401


@pytest.mark.asyncio
async def test_leaf_doctor_cv_pixel_analysis_distinguishes_uploaded_photos():
    healthy_green_b64 = _make_solid_leaf_png_b64((40, 150, 50))
    chlorotic_yellow_b64 = _make_solid_leaf_png_b64((225, 215, 55))
    necrotic_brown_b64 = _make_solid_leaf_png_b64((135, 78, 35))

    headers = {"Authorization": "Bearer dev-00000000-0000-0000-0000-000000000091"}
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        r_green = await client.post(
            "/v1/farm/leaf-doctor/diagnose",
            headers=headers,
            json={"crop_name": "Paddy", "symptom_text": "Uploaded leaf photo", "image_base64": healthy_green_b64},
        )
        r_yellow = await client.post(
            "/v1/farm/leaf-doctor/diagnose",
            headers=headers,
            json={"crop_name": "Paddy", "symptom_text": "Uploaded leaf photo", "image_base64": chlorotic_yellow_b64},
        )
        r_brown = await client.post(
            "/v1/farm/leaf-doctor/diagnose",
            headers=headers,
            json={"crop_name": "Groundnut", "symptom_text": "Uploaded leaf photo", "image_base64": necrotic_brown_b64},
        )
        assert r_green.status_code == 201
        assert r_yellow.status_code == 201
        assert r_brown.status_code == 201

        d_green = r_green.json()["data"]
        d_yellow = r_yellow.json()["data"]
        d_brown = r_brown.json()["data"]

        assert d_green["is_healthy"] is True
        assert d_yellow["is_healthy"] is False
        assert d_brown["is_healthy"] is False
        assert d_green["disease_or_pest_name"] != d_yellow["disease_or_pest_name"]
        assert "Tikka" in d_brown["disease_or_pest_name"]


@pytest.mark.asyncio
async def test_ai_gives_distinct_trained_answers_and_english_first_voice():
    headers = {"Authorization": "Bearer dev-00000000-0000-0000-0000-000000000092"}
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        # 1. Voice languages prioritize English first
        vl = await client.get("/v1/voice/languages", headers=headers)
        assert vl.status_code == 200
        assert vl.json()["data"]["default_language"] == "en"
        assert vl.json()["data"]["supported_languages"][0]["code"] == "en"

        # 2. Ask 4 very different AP rural questions -> verify 4 genuinely distinct answers!
        q1 = await client.post("/v1/ask", headers=headers, json={"message": "What paddy varieties and fertilizer schedule does ANGRAU recommend?", "language": "en"})
        q2 = await client.post("/v1/ask", headers=headers, json={"message": "How do I manage Black Thrips on Guntur Chilli?", "language": "en"})
        q3 = await client.post("/v1/ask", headers=headers, json={"message": "How do I prepare Jeevamrutham under APCNF natural farming?", "language": "en"})
        q4 = await client.post("/v1/ask", headers=headers, json={"message": "What dissolved oxygen level is safe for Vannamei shrimp aquaculture?", "language": "en"})

        msgs = [r.json()["data"]["message"] for r in (q1, q2, q3, q4)]
        assert len(set(msgs)) == 4
        assert any(k in msgs[0].lower() for k in ("bpt-5204", "paddy", "mtu"))
        assert any(k in msgs[1].lower() for k in ("thrips", "chilli", "spinetoram", "sticky"))
        assert any(k in msgs[2].lower() for k in ("jeevamrutham", "apcnf", "beejamrutham", "natural"))
        assert any(k in msgs[3].lower() for k in ("dissolved oxygen", "shrimp", "vannamei", "aerator"))
