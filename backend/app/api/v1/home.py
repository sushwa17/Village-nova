from datetime import datetime, timedelta, timezone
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
from app.services.accounts import account_service
from app.services.ap_villages import lookup_ap_village
from app.services.weather import get_localized_weather
from app.services.golden_path import golden_path_service
from app.schemas.scheme import ResidentEligibilityInput
from app.services.schemes import get_recommended_schemes
from app.services.reminders import scheme_tracking_service
from app.services.livestock import livestock_service
from app.services.education import education_service

router = APIRouter(prefix="/home", tags=["Home Dashboard"])
_IST = timezone(timedelta(hours=5, minutes=30))


def _time_of_day_greeting(name: str, preferred_language: str = "en") -> str:
    """Returns accurate IST time-of-day greeting prioritizing English first."""
    hour = datetime.now(_IST).hour
    display_name = (name or "Member").strip()
    if hour < 12:
        salutation = "Good morning"
    elif hour < 17:
        salutation = "Good afternoon"
    else:
        salutation = "Good evening"
    return f"{salutation}, {display_name}"


@router.get("", response_model=APIResponse[HomeDashboardPayload])
async def get_home_dashboard(
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """
    Returns aggregated ready-to-render payload for the Home Screen:
    Personalized IST greeting, resident's Andhra Pradesh village & district,
    LIVE Open-Meteo weather & spray advisory, today's actions, and progress stats.
    """
    member_profile = account_service.resolve_member_profile(
        current_user.user_id,
        profile_claims=current_user.profile_claims,
    )

    profile = None
    if db and not member_profile:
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

    demo_profile = _DEMO_PROFILES.get(current_user.user_id) if (not profile and not member_profile) else None

    if member_profile:
        name = member_profile["full_name"]
        village_id = member_profile.get("village_id")
        village_name = member_profile.get("village_name") or "Guntur"
        district_name = member_profile.get("district") or "Guntur"
        state_name = member_profile.get("state") or "Andhra Pradesh"
        lat = member_profile.get("latitude")
        lon = member_profile.get("longitude")
        crop_name = member_profile.get("primary_crop") or "Paddy"
        crop_stage = "vegetative"
        preferred_lang = member_profile.get("preferred_language") or "en"
        roles_list = member_profile.get("roles") or ["farmer"]
        land_acres = float(member_profile.get("land_acres", 2.5))
    elif profile:
        name = profile.full_name
        village_id = str(profile.village_id) if profile.village_id else None
        village_name = profile.village.name if profile.village else "Guntur"
        district_name = profile.village.district if profile.village else "Guntur"
        state_name = profile.village.state if profile.village else "Andhra Pradesh"
        ap_match = lookup_ap_village(village_name=village_name, district=district_name)
        lat = ap_match["latitude"] if ap_match else None
        lon = ap_match["longitude"] if ap_match else None
        active_crop = (
            profile.farms[0].crops[0]
            if profile.farms and profile.farms[0].crops
            else None
        )
        crop_name = active_crop.crop_name if active_crop else "Paddy"
        crop_stage = active_crop.current_stage if active_crop else "vegetative"
        preferred_lang = profile.preferred_language or "en"
        roles_list = [r.role for r in getattr(profile, "roles", [])] or ["farmer"]
        land_acres = float(profile.farms[0].land_acres) if profile.farms else 2.5
    elif demo_profile:
        name = demo_profile["full_name"]
        village_id = str(demo_profile.get("village_id") or "") or None
        raw_v = demo_profile.get("village_name") or "Guntur"
        village_name = raw_v.split("(")[0].strip()
        district_name = demo_profile.get("district") or (
            raw_v.split("(")[1].split(")")[0].strip() if "(" in raw_v else "Guntur"
        )
        state_name = demo_profile.get("state") or "Andhra Pradesh"
        ap_match = lookup_ap_village(village_name=village_name, district=district_name)
        lat = demo_profile.get("latitude") or (ap_match["latitude"] if ap_match else None)
        lon = demo_profile.get("longitude") or (ap_match["longitude"] if ap_match else None)
        crop_name = demo_profile.get("crop_name") or "Paddy"
        crop_stage = demo_profile.get("crop_stage") or "vegetative"
        preferred_lang = demo_profile.get("preferred_language") or "en"
        roles_list = demo_profile.get("roles") or ["farmer"]
        land_acres = float(demo_profile.get("land_acres", 2.5))
    else:
        name = "Ravi"
        default_ap = lookup_ap_village(village_name="Guntur", district="Guntur")
        village_id = str(default_ap["id"]) if default_ap else None
        village_name = "Guntur"
        district_name = "Guntur"
        state_name = "Andhra Pradesh"
        lat = default_ap["latitude"] if default_ap else 16.3067
        lon = default_ap["longitude"] if default_ap else 80.4365
        crop_name = "Paddy"
        crop_stage = "vegetative"
        preferred_lang = "en"
        roles_list = ["farmer"]
        land_acres = 2.5

    # Dynamic actions from resident tasks in DB
    if profile and profile.tasks:
        actions = []
        for t in profile.tasks:
            tag = "Irrigation"
            if "Inspect" in t.title or "leaves" in t.title:
                tag = f"{crop_name}"
            elif "observation" in t.title or "photo" in t.title:
                tag = "Leaf Scan"
            elif t.domain == "education":
                tag = "Education"
            elif t.domain == "scheme":
                tag = "Scheme"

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
        district=district_name,
        latitude=lat,
        longitude=lon,
    )
    is_live_weather = "Live Forecast" in (loc_weather.source or "")
    headline = (
        f"{loc_weather.condition} • {loc_weather.temp_c:.1f}°C"
        if not loc_weather.expected_rain_time
        else f"Rain Expected ({loc_weather.expected_rain_time}) • {loc_weather.temp_c:.1f}°C"
    )
    weather = WeatherSummary(
        headline=headline,
        temperature_c=loc_weather.temp_c,
        rainfall_mm=loc_weather.rainfall_mm,
        advisory=f"{loc_weather.advisory} (Best spray window: {loc_weather.best_spray_window})",
        condition=loc_weather.condition,
        humidity_pct=loc_weather.humidity_pct,
        wind_speed_kmh=loc_weather.wind_speed_kmh,
        rain_prob_pct=loc_weather.rain_prob_pct,
        spray_action=loc_weather.spray_action,
        best_spray_window=loc_weather.best_spray_window,
        source=loc_weather.source,
        is_live=is_live_weather,
    )

    scheme_rec = get_recommended_schemes(
        ResidentEligibilityInput(
            user_id=str(current_user.user_id),
            resident_name=name,
            village=village_name,
            state=state_name,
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

    loc_label = (
        f"{village_name}, {district_name} • {crop_name}"
        if village_name.lower() != district_name.lower()
        else f"{village_name}, AP • {crop_name}"
    )

    payload = HomeDashboardPayload(
        greeting=_time_of_day_greeting(name, preferred_lang),
        resident_name=name,
        location_label=loc_label,
        village_id=village_id,
        village_name=village_name,
        district=district_name,
        state=state_name,
        preferred_language=preferred_lang,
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
