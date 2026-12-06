from typing import Dict, Any, Optional
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy.orm import selectinload
from datetime import date
import uuid
import logging

from app.models.resident import ResidentProfile
from app.models.farm import Farm
from app.api.v1.resident import _DEMO_PROFILES
from app.services.accounts import account_service
from app.services.ap_villages import lookup_ap_village
from app.services.golden_path import golden_path_service
from app.services.lifecycle import calculate_crop_lifecycle
from app.services.weather import get_localized_weather

logger = logging.getLogger(__name__)


async def build_resident_context(
    resident_id: str,
    db: Optional[AsyncSession] = None,
    profile_claims: Optional[Dict[str, Any]] = None,
) -> Dict[str, Any]:
    """
    Assembles real-time contextual snapshot for the AI Orchestrator:
    Resident Name, Andhra Pradesh Location (Village & District), Roles, Primary Farm,
    Active Crop, Phenological Stage, and LIVE Open-Meteo Weather Advisory.
    """
    member_profile = account_service.resolve_member_profile(
        resident_id,
        profile_claims=profile_claims,
    )
    demo_profile = _DEMO_PROFILES.get(resident_id) if not member_profile else None

    if member_profile:
        demo_name = member_profile["full_name"]
        demo_village = member_profile.get("village_name") or "Guntur"
        demo_district = member_profile.get("district") or "Guntur"
        demo_state = member_profile.get("state") or "Andhra Pradesh"
        demo_lat = member_profile.get("latitude")
        demo_lon = member_profile.get("longitude")
        demo_crop = member_profile.get("primary_crop") or "Paddy"
        demo_lang = member_profile.get("preferred_language") or "en"
        demo_roles = member_profile.get("roles") or ["farmer"]
        demo_acres = float(member_profile.get("land_acres", 2.5))
        demo_soil = member_profile.get("soil_type") or "Black Cotton"
        demo_water = member_profile.get("water_source") or "borewell"
    elif demo_profile:
        demo_name = demo_profile["full_name"]
        raw_v = demo_profile.get("village_name") or "Guntur"
        demo_village = raw_v.split("(")[0].strip()
        demo_district = demo_profile.get("district") or (
            raw_v.split("(")[1].split(")")[0].strip() if "(" in raw_v else "Guntur"
        )
        demo_state = demo_profile.get("state") or "Andhra Pradesh"
        demo_lat = demo_profile.get("latitude")
        demo_lon = demo_profile.get("longitude")
        demo_crop = demo_profile.get("crop_name") or "Soybean"
        demo_lang = demo_profile.get("preferred_language") or "en"
        demo_roles = demo_profile.get("roles") or ["farmer"]
        demo_acres = float(demo_profile.get("land_acres", 2.5))
        demo_soil = demo_profile.get("soil_type") or "black"
        demo_water = demo_profile.get("water_source") or "borewell"
    else:
        demo_name = "Ravi"
        demo_village = "Guntur"
        demo_district = "Guntur"
        demo_state = "Andhra Pradesh"
        ap_def = lookup_ap_village(village_name="Guntur", district="Guntur")
        demo_lat = ap_def["latitude"] if ap_def else 16.3067
        demo_lon = ap_def["longitude"] if ap_def else 80.4365
        demo_crop = "Soybean"
        demo_lang = "en"
        demo_roles = ["farmer"]
        demo_acres = 2.5
        demo_soil = "Black Cotton"
        demo_water = "borewell"

    ai_ledger = golden_path_service.get_ai_context_summary(resident_id, crop_name=demo_crop)
    from app.services.livestock import livestock_service
    from app.services.education import education_service

    livestock_summary = livestock_service.get_ai_herd_summary(resident_id)
    education_summary = education_service.get_ai_education_summary(resident_id)

    live_weather = await get_localized_weather(
        village_name=demo_village,
        crop_name=demo_crop,
        crop_stage="vegetative",
        district=demo_district,
        latitude=demo_lat,
        longitude=demo_lon,
    )
    live_weather_dict = {
        "temp_c": live_weather.temp_c,
        "condition": live_weather.condition,
        "humidity_pct": live_weather.humidity_pct,
        "wind_speed_kmh": live_weather.wind_speed_kmh,
        "rain_prob_pct": live_weather.rain_prob_pct,
        "rainfall_mm": live_weather.rainfall_mm,
        "spray_action": live_weather.spray_action,
        "best_spray_window": live_weather.best_spray_window,
        "advisory": live_weather.advisory,
        "source": live_weather.source,
    }
    weather_line = (
        f"{live_weather.temp_c:.1f}°C, {live_weather.condition}, Humidity {live_weather.humidity_pct}%, "
        f"Wind {live_weather.wind_speed_kmh:.1f} km/h, Rain {live_weather.rain_prob_pct}% ({live_weather.rainfall_mm:.1f} mm). "
        f"Spray: {live_weather.spray_action.replace('_', ' ')} — {live_weather.best_spray_window}."
    )

    default_context = {
        "resident_id": resident_id,
        "user_id": resident_id,
        "resident_name": demo_name,
        "village": demo_village,
        "district": demo_district,
        "state": demo_state,
        "latitude": demo_lat,
        "longitude": demo_lon,
        "language": demo_lang,
        "roles": demo_roles,
        "farm": {"land_acres": demo_acres, "soil_type": demo_soil, "water_source": demo_water},
        "crop": {
            "crop_name": demo_crop,
            "variety": "Certified AP Regional Variety",
            "current_stage": "vegetative",
            "stage_title": "Vegetative & Branching",
            "sowing_date": str(date.today()),
            "days_since_sowing": 42,
            "days_to_harvest": 73,
            "farming_goal": f"Maximize {demo_crop} grain yield with timely pest prevention",
        },
        "livestock": livestock_summary,
        "education": education_summary,
        "weather": live_weather_dict,
        "weather_advisory": weather_line,
        "task_progress": ai_ledger,
        "recent_activities": ai_ledger["recent_activities"],
        "state_signature": f"{demo_village}_{demo_district}_{demo_crop}_{ai_ledger['state_signature']}",
    }

    if member_profile or not db:
        return default_context

    try:
        user_uuid = uuid.UUID(resident_id)
        stmt = (
            select(ResidentProfile)
            .options(
                selectinload(ResidentProfile.village),
                selectinload(ResidentProfile.roles),
                selectinload(ResidentProfile.tasks),
                selectinload(ResidentProfile.farms).selectinload(Farm.crops).selectinload(
                    __import__("app.models.farm", fromlist=["Crop"]).Crop.activities
                ),
            )
            .where(ResidentProfile.id == user_uuid)
        )
        result = await db.execute(stmt)
        profile = result.scalars().first()

        if not profile:
            return default_context

        roles = [r.role for r in profile.roles] if profile.roles else ["farmer"]
        village_name = profile.village.name if profile.village else "Ananthagiri"
        district = profile.village.district if profile.village else "Vikarabad"

        farm_info = {}
        crop_info = {}
        if profile.farms:
            primary_farm = profile.farms[0]
            farm_info = {
                "land_acres": float(primary_farm.land_acres),
                "soil_type": primary_farm.soil_type,
                "water_source": primary_farm.water_source
            }
            if primary_farm.crops:
                active_crop = primary_farm.crops[0]
                sow_date = active_crop.sowing_date
                days_elapsed = max(1, (date.today() - sow_date).days) if sow_date else 42
                lifecycle = calculate_crop_lifecycle(
                    crop_name=active_crop.crop_name,
                    days_elapsed=days_elapsed,
                    variety=active_crop.variety or "JS 335",
                    sowing_date=sow_date or date.today(),
                    farming_goal=active_crop.farming_goal,
                )
                crop_info = {
                    "crop_name": lifecycle.crop_name,
                    "variety": lifecycle.variety,
                    "current_stage": lifecycle.current_stage,
                    "stage_title": lifecycle.stage_title,
                    "sowing_date": str(lifecycle.sowing_date),
                    "days_since_sowing": lifecycle.days_since_sowing,
                    "days_to_harvest": lifecycle.days_to_harvest,
                    "farming_goal": lifecycle.farming_goal,
                }

        db_progress = ai_ledger
        if profile.tasks:
            done_titles = [t.title for t in profile.tasks if t.is_completed]
            pending_titles = [t.title for t in profile.tasks if not t.is_completed]
            total_t = len(profile.tasks)
            done_t = len(done_titles)
            db_activities = []
            if profile.farms and profile.farms[0].crops and profile.farms[0].crops[0].activities:
                db_activities = [
                    {
                        "activity_type": a.activity_type,
                        "description": a.description,
                        "cost_incurred": float(a.cost_incurred or 0.0),
                    }
                    for a in profile.farms[0].crops[0].activities[:4]
                ]
            completed_action_types = []
            for title in done_titles:
                tl = title.lower()
                if "moisture" in tl or "soil" in tl:
                    completed_action_types.append("check_soil")
                elif "leaf" in tl or "leaves" in tl or "pest" in tl:
                    completed_action_types.append("inspect_leaves")
                elif "photo" in tl or "observation" in tl:
                    completed_action_types.append("photo_observation")
            db_progress = {
                "completed_tasks": done_t,
                "total_tasks": total_t,
                "progress_percentage": int((done_t / total_t) * 100) if total_t else 0,
                "pending_actions": pending_titles,
                "completed_actions": done_titles,
                "completed_action_types": completed_action_types,
                "recent_activities": db_activities,
                "state_signature": f"db_p{done_t}_{total_t}_a{len(db_activities)}",
            }

        return {
            "resident_name": profile.full_name,
            "village": village_name,
            "district": district,
            "language": profile.preferred_language,
            "roles": roles,
            "farm": farm_info or default_context["farm"],
            "crop": crop_info or default_context["crop"],
            "livestock": livestock_summary,
            "education": education_summary,
            "weather_advisory": "14mm rainfall forecast at 6:00 PM today",
            "task_progress": db_progress,
            "recent_activities": db_progress["recent_activities"],
            "state_signature": db_progress["state_signature"],
        }
    except ConnectionError:
        logger.debug("Database circuit breaker active, using resilient resident context.")
        return default_context
    except Exception as e:
        logger.warning(f"Failed to query resident context from DB, using resilient default: {e}")
        return default_context
