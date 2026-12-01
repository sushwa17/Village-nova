"""
VillageNova Week 19 Integration & Unit Tests:
Education, Scholarships, Rural Youth Career Tracks, Study Milestones, Bilingual Daily Quiz,
Education Specialist AI Tools, Home Dashboard Summary Integration & RLS Migration Verification.
"""

import os
import pytest
from httpx import AsyncClient, ASGITransport

from app.main import app
from app.agents.dispatcher import dispatcher
from app.services.education import education_service, evaluate_scholarship_match, SCHOLARSHIP_CATALOG


HEADERS = {"Authorization": "Bearer demo-token-week19-edu"}


def test_week19_supabase_migration_exists_with_rls():
    migration_path = os.path.abspath(
        os.path.join(
            os.path.dirname(__file__),
            "..",
            "..",
            "supabase",
            "migrations",
            "20261215000000_week19_education_scholarship_hub.sql",
        )
    )
    assert os.path.exists(migration_path), f"Missing Week 19 SQL migration at {migration_path}"
    with open(migration_path, "r", encoding="utf-8") as f:
        sql = f.read()
    for token in [
        "education_profiles",
        "scholarship_bookmarks",
        "learning_milestones",
        "education_quiz_attempts",
        "ENABLE ROW LEVEL SECURITY",
        "auth.uid() = resident_id",
    ]:
        assert token in sql


def test_deterministic_scholarship_eligibility_girls_and_income():
    pragati = next(s for s in SCHOLARSHIP_CATALOG if s["code"] == "aicte_pragati_girls")
    eligible_boy, _, _ = evaluate_scholarship_match(pragati, "iti_diploma", 150000, is_girl_student=False)
    eligible_girl, score_girl, _ = evaluate_scholarship_match(pragati, "iti_diploma", 150000, is_girl_student=True)
    assert eligible_boy is False
    assert eligible_girl is True
    assert score_girl >= 90

    epass = next(s for s in SCHOLARSHIP_CATALOG if s["code"] == "ts_epass_postmatric")
    over_income, _, _ = evaluate_scholarship_match(epass, "inter_12", 450000, is_girl_student=False)
    assert over_income is False


@pytest.mark.asyncio
async def test_education_dashboard_profile_bookmark_milestone_and_quiz_flow():
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        # 1. Fetch Education Dashboard
        resp = await client.get("/v1/education", headers=HEADERS)
        assert resp.status_code == 200
        data = resp.json()["data"]
        assert data["eligible_scholarships_count"] >= 4
        assert len(data["matched_scholarships"]) == 8
        assert len(data["career_tracks"]) == 5
        assert len(data["daily_quiz"]) == 3
        initial_xp = data["profile"]["total_xp"]

        # 2. Update Learner Profile (switch to girl student in ITI / Agri-Polytechnic -> unlocks AICTE Pragati!)
        upd = await client.put(
            "/v1/education/profile",
            headers=HEADERS,
            json={
                "grade_level": "iti_diploma",
                "is_girl_student": True,
                "family_income_inr": 140000,
                "target_goal": "Agri-Polytechnic & AICTE Pragati",
            },
        )
        assert upd.status_code == 200
        assert upd.json()["data"]["grade_level"] == "iti_diploma"
        assert upd.json()["data"]["is_girl_student"] is True

        dash2 = (await client.get("/v1/education", headers=HEADERS)).json()["data"]
        pragati = next(s for s in dash2["matched_scholarships"] if s["code"] == "aicte_pragati_girls")
        assert pragati["is_eligible"] is True

        # 3. Invalid grade level returns 400
        bad_upd = await client.put(
            "/v1/education/profile",
            headers=HEADERS,
            json={"grade_level": "invalid_stage"},
        )
        assert bad_upd.status_code == 400

        # 4. Toggle Scholarship Bookmark
        bm = await client.post("/v1/education/scholarships/aicte_pragati_girls/bookmark", headers=HEADERS)
        assert bm.status_code == 200
        assert bm.json()["data"]["is_bookmarked"] is True

        # 5. Schedule Telugu Voice Deadline Reminder -> verifies delivery into GET /v1/notifications
        rem = await client.post(
            "/v1/education/scholarships/aicte_pragati_girls/remind",
            headers=HEADERS,
            json={"days_before_deadline": 7, "language": "te"},
        )
        assert rem.status_code == 201
        rem_data = rem.json()["data"]
        assert "లక్ష్మి" in rem_data["voice_script"]
        assert rem_data["scholarship_code"] == "aicte_pragati_girls"

        notif_resp = await client.get("/v1/notifications", headers=HEADERS)
        assert notif_resp.status_code == 200
        notifs = notif_resp.json()["data"]["notifications"]
        assert any(n["domain"] == "education" and n["related_code"] == "aicte_pragati_girls" for n in notifs)

        # 6. Toggle Learning Milestone -> awards XP
        ms = await client.post("/v1/education/milestones/ms_income_cert/toggle", headers=HEADERS)
        assert ms.status_code == 200
        ms_data = ms.json()["data"]
        assert ms_data["milestone"]["completed"] is True
        assert ms_data["total_xp"] > initial_xp

        # 7. Submit Daily Bilingual Practice Quiz (perfect 3/3 score)
        quiz = await client.post(
            "/v1/education/quiz/submit",
            headers=HEADERS,
            json={"answers": {"q_agri_1": 0, "q_scheme_2": 0, "q_math_3": 1}},
        )
        assert quiz.status_code == 200
        q_data = quiz.json()["data"]
        assert q_data["score"] == 3
        assert q_data["percentage"] == 100
        assert q_data["xp_earned"] == 60
        assert len(q_data["feedback"]) == 3
        assert all(f["is_correct"] for f in q_data["feedback"])

        # 8. Verify Home Dashboard includes Week 19 Education summary metrics
        home = (await client.get("/v1/home", headers=HEADERS)).json()["data"]
        assert home["scholarship_matches_count"] >= 4
        assert home["study_streak_days"] >= 4
        assert home["completed_study_milestones"] >= 3
        assert home["total_study_milestones"] == 4


@pytest.mark.asyncio
async def test_education_ai_tools_orchestrator_and_action_execution():
    # 1. Verify all 3 Week 19 tools are registered in ToolDispatcher
    tool_names = {t.name for t in dispatcher.list_tools()}
    assert {
        "match_student_scholarships",
        "get_rural_career_roadmap",
        "get_exam_study_plan",
    }.issubset(tool_names)

    # 2. Direct tool execution checks
    sch_tool = await dispatcher.execute_tool(
        "match_student_scholarships",
        {"grade_level": "inter_12", "family_income_inr": 150000, "is_girl_student": True},
    )
    assert sch_tool.success is True
    assert sch_tool.data["eligible_count"] >= 5

    career_tool = await dispatcher.execute_tool(
        "get_rural_career_roadmap",
        {"grade_level": "class_10", "interest_area": "drone"},
    )
    assert career_tool.success is True
    assert "Drone" in career_tool.data["recommended_tracks"][0]["title"]

    # 3. End-to-end Ask VillageNova orchestrator routing for Scholarship & Career queries
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        ask_resp = await client.post(
            "/v1/ask",
            headers=HEADERS,
            json={
                "message": "Which scholarships can a girl student in Inter apply for?",
                "language": "te",
            },
        )
        assert ask_resp.status_code == 200
        ai_data = ask_resp.json()["data"]
        assert "scholarship" in ai_data["message"].lower()
        action_types = {a["action_type"] for a in ai_data["actions"]}
        assert "education_scholarships" in action_types
        assert "education_scholarship_remind" in action_types

        # 4. Execute education_exam_plan action card
        exec_resp = await client.post(
            "/v1/ask/action",
            headers=HEADERS,
            json={
                "action_id": "edu_plan_1",
                "action_type": "education_exam_plan",
                "payload": {"target_exam": "TS POLYCET / Agri-Polytechnic", "days_remaining": 45},
            },
        )
        assert exec_resp.status_code == 200
        exec_data = exec_resp.json()["data"]
        assert exec_data["action_status"] == "retrieved"
        assert len(exec_data["result_data"]["daily_schedule"]) == 4
