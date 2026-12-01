from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy.orm import selectinload
import uuid

from app.core.database import get_db
from app.core.security import get_current_user, AuthenticatedResident
from app.api.v1.resident import _DEMO_PROFILES
from app.models.resident import ResidentProfile
from app.models.farm import Farm
from app.schemas.home import HomeDashboardPayload, WeatherSummary, TodayActionItem, ProgressSummary
from app.schemas.common import APIResponse
from app.services.weather import get_localized_weather
from app.services.golden_path import golden_path_service
from app.schemas.scheme import ResidentEligibilityInput
from app.services.schemes import get_recommended_schemes
from app.services.reminders import scheme_tracking_service
from app.services.livestock import livestock_service
from app.services.education import education_service

router = APIRouter(prefix="/home", tags=["Home Dashboard"])


@router.get("", response_model=APIResponse[HomeDashboardPayload])
async def get_home_dashboard(
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """
    Returns aggregated ready-to-render payload for the Flutter Home Screen:
    Greeting, location, hyperlocal weather & spray advisory, today's actions, and progress stats.
    """
    profile = None
    if db:
        try:
            user_uuid = uuid.UUID(current_user.user_id)
            stmt = (
                select(ResidentProfile)
                .options(
                    selectinload(ResidentProfile.village),
                    selectinload(ResidentProfile.farms).selectinload(Farm.crops),
                    selectinload(ResidentProfile.tasks),
                )
                .where(ResidentProfile.id == user_uuid)
            )
            result = await db.execute(stmt)
            profile = result.scalars().first()
        except Exception:
            profile = None

    demo_profile = _DEMO_PROFILES.get(current_user.user_id) if not profile else None
    name = profile.full_name if profile else (demo_profile["full_name"] if demo_profile else "Ravi")
    village_name = (
        profile.village.name
        if profile and profile.village
        else (
            demo_profile["village_name"].split("(")[0].strip()
            if demo_profile and demo_profile.get("village_name")
            else "Ananthagiri"
        )
    )
    active_crop = (
        profile.farms[0].crops[0]
        if profile and profile.farms and profile.farms[0].crops
        else None
    )
    crop_name = active_crop.crop_name if active_crop else (demo_profile.get("crop_name", "Soybean") if demo_profile else "Soybean")
    crop_stage = active_crop.current_stage if active_crop else (demo_profile.get("crop_stage", "vegetative") if demo_profile else "vegetative")

    # Dynamic actions from resident tasks in DB
    if profile and profile.tasks:
        actions = []
        for t in profile.tasks:
            tag = "💧 Irrigation"
            if "Inspect" in t.title or "leaves" in t.title:
                tag = f"🌱 {crop_name}"
            elif "observation" in t.title or "photo" in t.title:
                tag = "📷 Observation"
            elif t.domain == "education":
                tag = "🎓 Education"
            elif t.domain == "scheme":
                tag = "🏛️ Scheme"

            actions.append(
                TodayActionItem(
                    id=str(t.id),
                    title=t.title,
                    tag=tag,
                    action_type="farm_task",
                    completed=t.is_completed,
                )
            )
        completed_cnt = sum(1 for t in profile.tasks if t.is_completed)
        total_cnt = len(profile.tasks)
        pct = int((completed_cnt / total_cnt) * 100) if total_cnt > 0 else 0
        progress = ProgressSummary(
            completed=completed_cnt,
            total=total_cnt,
            percentage=pct,
        )
    else:
        actions = golden_path_service.get_tasks(current_user.user_id, crop_name=crop_name)
        progress = golden_path_service.get_progress(current_user.user_id, crop_name=crop_name)

    loc_weather = await get_localized_weather(
        village_name=village_name,
        crop_name=crop_name,
        crop_stage=crop_stage,
    )
    headline = (
        f"Rain Expected ({loc_weather.expected_rain_time})"
        if loc_weather.expected_rain_time
        else f"{loc_weather.condition} • {loc_weather.spray_action.replace('_', ' ').title()}"
    )
    weather = WeatherSummary(
        headline=headline,
        temperature_c=loc_weather.temp_c,
        rainfall_mm=loc_weather.rainfall_mm,
        advisory=f"{loc_weather.advisory} (Best spray window: {loc_weather.best_spray_window})",
    )

    roles_list = (
        [r.role for r in getattr(profile, "roles", [])]
        if profile and getattr(profile, "roles", None)
        else (demo_profile.get("roles", ["farmer"]) if demo_profile else ["farmer"])
    )
    land_acres = (
        float(profile.farms[0].land_acres)
        if profile and profile.farms
        else float(demo_profile.get("land_acres", 2.5) if demo_profile else 2.5)
    )
    scheme_rec = get_recommended_schemes(
        ResidentEligibilityInput(
            user_id=str(current_user.user_id),
            resident_name=name,
            village=village_name,
            roles=roles_list or ["farmer"],
            land_acres=land_acres,
            crop_name=crop_name,
        )
    )

    tracked_cnt, unread_notif_cnt = scheme_tracking_service.get_home_counts(
        user_id=str(current_user.user_id),
        resident_name=name,
    )
    livestock_cnt, today_milk_liters, due_vac_cnt = livestock_service.get_home_counts(
        user_id=str(current_user.user_id)
    )
    scholarship_cnt, study_streak, edu_done, edu_total = education_service.get_home_counts(
        user_id=str(current_user.user_id)
    )

    payload = HomeDashboardPayload(
        greeting=f"Good morning, {name} 👋",
        resident_name=name,
        location_label=f"{village_name} • {crop_name} Season",
        active_crop=crop_name,
        weather=weather,
        today_actions=actions,
        progress=progress,
        village_updates_count=4,
        scheme_matches_count=scheme_rec.eligible_count,
        tracked_schemes_count=tracked_cnt,
        unread_notifications_count=unread_notif_cnt,
        livestock_count=livestock_cnt,
        today_milk_liters=today_milk_liters,
        due_vaccinations_count=due_vac_cnt,
        scholarship_matches_count=scholarship_cnt,
        study_streak_days=study_streak,
        completed_study_milestones=edu_done,
        total_study_milestones=edu_total,
    )

    return APIResponse(data=payload)
