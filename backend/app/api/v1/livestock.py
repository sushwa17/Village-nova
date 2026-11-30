"""
VillageNova Week 18 API Routes: My Livestock Space, Dairy Milk Yield Logging,
Vaccination Schedule & Multilingual Voice Reminder Sync.
"""

from datetime import datetime, timezone
from typing import Any, Dict, List
import uuid

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.resident import _DEMO_PROFILES
from app.core.database import get_db
from app.core.security import AuthenticatedResident, get_current_user
from app.models.livestock import LivestockProfile, LivestockRecord
from app.schemas.common import APIResponse
from app.schemas.livestock import (
    LivestockCreateRequest,
    LivestockHealthRecordRequest,
    LivestockRecordOut,
    LivestockReminderOut,
    LivestockReminderRequest,
    LivestockSpaceDashboardOut,
    MilkYieldEntryOut,
    MilkYieldLogRequest,
    VaccinationScheduleItemOut,
)
from app.services.livestock import livestock_service

router = APIRouter(prefix="/livestock", tags=["My Livestock & Cattle Specialist"])


def _resolve_resident_name(user_id: str) -> str:
    demo = _DEMO_PROFILES.get(user_id)
    if demo and demo.get("full_name"):
        return str(demo["full_name"])
    return "Ravi"


@router.get("", response_model=APIResponse[LivestockSpaceDashboardOut])
async def get_livestock_dashboard(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns the complete My Livestock space dashboard (animals, vaccination schedule, milk logs)."""
    dashboard = livestock_service.get_dashboard(str(current_user.user_id))
    return APIResponse(data=dashboard)


@router.post("", response_model=APIResponse[Dict[str, Any]], status_code=status.HTTP_201_CREATED)
async def create_livestock_profile(
    payload: LivestockCreateRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Registers a new livestock animal (buffalo, cow, goat, sheep, ox),
    generates its deterministic ICAR/NADCP vaccination & deworming schedule,
    and pushes an initial vaccination reminder to the resident's notification inbox.
    """
    user_id = str(current_user.user_id)
    resident_name = _resolve_resident_name(user_id)
    animal_uuid = uuid.uuid4()

    try:
        animal_out, schedule_items = livestock_service.register_animal(
            user_id=user_id,
            payload=payload,
            resident_name=resident_name,
            explicit_id=str(animal_uuid),
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))

    # Best-effort persistence to PostgreSQL when database session is live
    if db is not None:
        try:
            user_uuid = uuid.UUID(user_id)
            db_animal = LivestockProfile(
                id=animal_uuid,
                resident_id=user_uuid,
                animal_name=animal_out.animal_name,
                tag_number=animal_out.tag_number,
                species=animal_out.species,
                breed=animal_out.breed,
                age_months=animal_out.age_months,
                weight_kg=animal_out.weight_kg,
                lactation_stage=animal_out.lactation_stage,
                daily_milk_target_liters=animal_out.daily_milk_target_liters,
                health_status=animal_out.health_status,
                notes=animal_out.notes,
                created_at=datetime.now(timezone.utc),
                updated_at=datetime.now(timezone.utc),
            )
            db.add(db_animal)
            await db.commit()
        except Exception:
            try:
                await db.rollback()
            except Exception:
                pass

    return APIResponse(
        data={
            "animal": animal_out.model_dump(mode="json"),
            "vaccination_schedule": [s.model_dump(mode="json") for s in schedule_items],
        }
    )


@router.get("/{livestock_id}/vaccinations", response_model=APIResponse[List[VaccinationScheduleItemOut]])
async def get_animal_vaccination_schedule(
    livestock_id: str,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns the deterministic NADCP/ICAR vaccination & deworming schedule for a single animal."""
    items = livestock_service.get_animal_vaccinations(str(current_user.user_id), livestock_id)
    if items is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Livestock profile not found")
    return APIResponse(data=items)


@router.post(
    "/{livestock_id}/vaccination-reminders",
    response_model=APIResponse[LivestockReminderOut],
    status_code=status.HTTP_201_CREATED,
)
async def trigger_vaccination_voice_reminder(
    livestock_id: str,
    payload: LivestockReminderRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Schedules a localized (Telugu/Hindi/English) voice & push vaccination alert
    for the animal and delivers it into GET /v1/notifications.
    """
    user_id = str(current_user.user_id)
    resident_name = _resolve_resident_name(user_id)
    try:
        reminder = livestock_service.schedule_vaccination_reminder(
            user_id=user_id,
            livestock_id=livestock_id,
            payload=payload,
            resident_name=resident_name,
        )
    except KeyError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))
    return APIResponse(data=reminder)


@router.post(
    "/milk-logs",
    response_model=APIResponse[MilkYieldEntryOut],
    status_code=status.HTTP_201_CREATED,
)
async def log_milk_yield_general(
    payload: MilkYieldLogRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Logs a morning/evening/daily milk yield entry and estimates Vijaya Dairy cooperative payout."""
    return await _handle_milk_log(payload, None, current_user, db)


@router.post(
    "/{livestock_id}/milk-logs",
    response_model=APIResponse[MilkYieldEntryOut],
    status_code=status.HTTP_201_CREATED,
)
async def log_milk_yield_for_animal(
    livestock_id: str,
    payload: MilkYieldLogRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Logs a milk yield entry for a specific livestock profile."""
    return await _handle_milk_log(payload, livestock_id, current_user, db)


async def _handle_milk_log(
    payload: MilkYieldLogRequest,
    livestock_id_override: str | None,
    current_user: AuthenticatedResident,
    db: AsyncSession,
) -> APIResponse[MilkYieldEntryOut]:
    user_id = str(current_user.user_id)
    try:
        entry = livestock_service.log_milk_yield(
            user_id=user_id,
            payload=payload,
            livestock_id_override=livestock_id_override,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))
    except KeyError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))

    if db is not None:
        try:
            db_rec = LivestockRecord(
                id=uuid.UUID(entry.id),
                livestock_id=uuid.UUID(entry.livestock_id),
                resident_id=uuid.UUID(user_id),
                record_type="milk_yield",
                title=f"{entry.milking_session.title()} Milk Yield ({entry.milk_liters} L)",
                milk_liters=entry.milk_liters,
                fat_percentage=entry.fat_percentage,
                milking_session=entry.milking_session,
                dose_notes=entry.notes,
                recorded_at=entry.recorded_at,
                status="completed",
            )
            db.add(db_rec)
            await db.commit()
        except Exception:
            try:
                await db.rollback()
            except Exception:
                pass

    return APIResponse(data=entry)


@router.post(
    "/{livestock_id}/records",
    response_model=APIResponse[LivestockRecordOut],
    status_code=status.HTTP_201_CREATED,
)
async def log_livestock_health_record(
    livestock_id: str,
    payload: LivestockHealthRecordRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Records a completed vaccination, deworming, vet visit, or feed log.
    When completing a scheduled vaccine_code (e.g. 'fmd' or 'deworming'),
    automatically advances the next due date according to ICAR/NADCP cadence.
    """
    user_id = str(current_user.user_id)
    try:
        record = livestock_service.add_health_record(
            user_id=user_id,
            livestock_id=livestock_id,
            payload=payload,
        )
    except KeyError as exc:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(exc))

    if db is not None:
        try:
            db_rec = LivestockRecord(
                id=uuid.UUID(record.id),
                livestock_id=uuid.UUID(record.livestock_id),
                resident_id=uuid.UUID(user_id),
                record_type=record.record_type,
                title=record.title,
                vaccine_code=record.vaccine_code,
                vaccine_name=record.vaccine_name,
                dose_notes=record.dose_notes,
                cost_inr=record.cost_inr,
                recorded_at=record.recorded_at,
                next_due_date=record.next_due_date,
                status=record.status,
            )
            db.add(db_rec)
            await db.commit()
        except Exception:
            try:
                await db.rollback()
            except Exception:
                pass

    return APIResponse(data=record)
