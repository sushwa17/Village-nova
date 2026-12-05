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
from app.services.golden_path import golden_path_service
from app.services.lifecycle import calculate_crop_lifecycle

logger = logging.getLogger(__name__)


async def build_resident_context(resident_id: str, db: Optional[AsyncSession] = None) -> Dict[str, Any]:
    """
    Assembles real-time contextual snapshot for the AI Orchestrator:
    Resident Name, Location, Roles, Primary Farm, Active Crop, Phenological Stage,
    Days Elapsed, Harvest Horizon, and Active Weather Advisory.
    Gracefully falls back to baseline defaults if DB is offline or mock.
    """
    demo_profile = _DEMO_PROFILES.get(resident_id)
    demo_name = demo_profile["full_name"] if demo_profile else "Ravi"
    demo_village = (
        demo_profile["village_name"].split("(")[0].strip()
        if demo_profile and demo_profile.get("village_name")
        else "Ananthagiri"
    )
    demo_crop = demo_profile.get("crop_name", "Soybean") if demo_profile else "Soybean"
    demo_lang = demo_profile.get("preferred_language", "te") if demo_profile else "te"
    demo_roles = demo_profile.get("roles", ["farmer"]) if demo_profile else ["farmer"]

    ai_ledger = golden_path_service.get_ai_context_summary(resident_id, crop_name=demo_crop)
    from app.services.livestock import livestock_service
    from app.services.education import education_service

    livestock_summary = livestock_service.get_ai_herd_summary(resident_id)
    education_summary = education_service.get_ai_education_summary(resident_id)

    default_context = {
        "resident_name": demo_name,
        "village": demo_village,
        "district": "Vikarabad",
        "language": demo_lang,
        "roles": demo_roles,
        "farm": {"land_acres": 2.5, "soil_type": "black", "water_source": "borewell"},
        "crop": {
            "crop_name": demo_crop,
            "variety": "JS 335 (Certified High Yield)",
            "current_stage": "vegetative",
            "stage_title": "Vegetative & Branching",
            "sowing_date": "2024-06-15",
            "days_since_sowing": 42,
            "days_to_harvest": 73,
            "farming_goal": f"Maximize {demo_crop} grain yield with timely pest prevention",
        },
        "livestock": livestock_summary,
        "education": education_summary,
        "weather_advisory": "14mm rainfall forecast at 6:00 PM today",
        "task_progress": ai_ledger,
        "recent_activities": ai_ledger["recent_activities"],
        "state_signature": ai_ledger["state_signature"],
    }

    if not db:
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
