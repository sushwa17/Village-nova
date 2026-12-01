"""
VillageNova Week 19 API Routes:
Education, Scholarships, Rural Youth Career Tracks, Study Milestones & Daily Practice Quiz.
"""

from fastapi import APIRouter, Depends, HTTPException, status

from app.api.v1.resident import _DEMO_PROFILES
from app.core.security import AuthenticatedResident, get_current_user
from app.schemas.common import APIResponse
from app.schemas.education import (
    EducationDashboardOut,
    EducationProfileOut,
    EducationProfileUpdateRequest,
    MilestoneToggleOut,
    QuizSubmitRequest,
    QuizSubmitResponse,
    ScholarshipBookmarkOut,
    ScholarshipReminderOut,
    ScholarshipReminderRequest,
)
from app.services.education import education_service

router = APIRouter(prefix="/education", tags=["Education, Scholarships & Rural Youth Careers"])


def _resolve_resident_name(user_id: str) -> str:
    demo = _DEMO_PROFILES.get(user_id)
    if demo and demo.get("full_name"):
        return str(demo["full_name"])
    return "Ravi"


@router.get("", response_model=APIResponse[EducationDashboardOut])
async def get_education_dashboard(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns the personalized Education, Scholarships, Career Tracks & Practice Quiz dashboard."""
    user_id = str(current_user.user_id)
    dash = education_service.get_dashboard(user_id, resident_name=_resolve_resident_name(user_id))
    return APIResponse(data=dash)


@router.put("/profile", response_model=APIResponse[EducationProfileOut])
async def update_education_profile(
    payload: EducationProfileUpdateRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Updates the learner's academic stage, target goal, income bracket, or girl-student focus."""
    user_id = str(current_user.user_id)
    try:
        updated = education_service.update_profile(
            user_id=user_id,
            payload=payload,
            resident_name=_resolve_resident_name(user_id),
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))
    return APIResponse(data=updated)


@router.post("/scholarships/{scholarship_code}/bookmark", response_model=APIResponse[ScholarshipBookmarkOut])
async def toggle_scholarship_bookmark(
    scholarship_code: str,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Bookmarks or unbookmarks a government scholarship for quick tracking."""
    user_id = str(current_user.user_id)
    try:
        res = education_service.toggle_bookmark(
            user_id=user_id,
            scholarship_code=scholarship_code,
            resident_name=_resolve_resident_name(user_id),
        )
    except KeyError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))
    return APIResponse(data=res)


@router.post(
    "/scholarships/{scholarship_code}/remind",
    response_model=APIResponse[ScholarshipReminderOut],
    status_code=status.HTTP_201_CREATED,
)
async def schedule_scholarship_voice_reminder(
    scholarship_code: str,
    payload: ScholarshipReminderRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Schedules a Telugu/Hindi/English voice deadline reminder into GET /v1/notifications."""
    user_id = str(current_user.user_id)
    try:
        reminder = education_service.schedule_scholarship_reminder(
            user_id=user_id,
            scholarship_code=scholarship_code,
            payload=payload,
            resident_name=_resolve_resident_name(user_id),
        )
    except KeyError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))
    return APIResponse(data=reminder)


@router.post("/milestones/{milestone_id}/toggle", response_model=APIResponse[MilestoneToggleOut])
async def toggle_learning_milestone(
    milestone_id: str,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Toggles completion status on a study/scholarship milestone and updates learner XP."""
    user_id = str(current_user.user_id)
    try:
        res = education_service.toggle_milestone(
            user_id=user_id,
            milestone_id=milestone_id,
            resident_name=_resolve_resident_name(user_id),
        )
    except KeyError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))
    return APIResponse(data=res)


@router.post("/quiz/submit", response_model=APIResponse[QuizSubmitResponse])
async def submit_daily_practice_quiz(
    payload: QuizSubmitRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Evaluates answers for the daily bilingual practice quiz, returns explanations, and awards XP."""
    user_id = str(current_user.user_id)
    res = education_service.submit_daily_quiz(
        user_id=user_id,
        payload=payload,
        resident_name=_resolve_resident_name(user_id),
    )
    return APIResponse(data=res)
