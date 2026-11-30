from typing import List, Optional
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy.orm import selectinload

from app.api.v1.resident import _DEMO_PROFILES
from app.core.database import get_db
from app.core.security import AuthenticatedResident, get_current_user
from app.models.farm import Farm
from app.models.resident import ResidentProfile
from app.models.scheme import Scheme, SchemeApplication, SchemeMatch, SchemeReminder
from app.schemas.common import APIResponse
from app.schemas.scheme import (
    RecommendedSchemesOut,
    ResidentEligibilityInput,
    SchemeApplicationOut,
    SchemeChecklistResponseOut,
    SchemeChecklistUpdate,
    SchemeEvaluatedOut,
    SchemeReminderCreateRequest,
    SchemeReminderOut,
    SchemeSaveResponseOut,
    SchemeTrackRequest,
)
from app.services.reminders import scheme_tracking_service
from app.services.schemes import (
    explore_all_schemes,
    get_recommended_schemes,
    get_saved_schemes,
    toggle_save_scheme,
    update_document_checklist,
)

router = APIRouter(prefix="/schemes", tags=["Government Schemes"])


async def resolve_resident_scheme_profile(
    current_user: AuthenticatedResident,
    db: Optional[AsyncSession],
    override_roles: Optional[str] = None,
    override_land_acres: Optional[float] = None,
    override_crop: Optional[str] = None,
    override_income: Optional[int] = None,
) -> ResidentEligibilityInput:
    """Resolves resident roles, landholding, crop, and village from PostgreSQL or demo store."""
    resident_name = "Ravi"
    village_name = "Ananthagiri"
    state_name = "Telangana"
    roles: List[str] = ["farmer"]
    land_acres = 2.5
    crop_name = "Soybean"
    water_source = "borewell"

    demo = _DEMO_PROFILES.get(str(current_user.user_id))
    if demo:
        resident_name = demo.get("full_name", resident_name)
        raw_v = demo.get("village_name") or village_name
        village_name = raw_v.split("(")[0].strip()
        roles = list(demo.get("roles") or roles)
        land_acres = float(demo.get("land_acres", land_acres))
        crop_name = demo.get("crop_name", crop_name)
        water_source = demo.get("water_source", water_source)

    if db:
        try:
            user_uuid = uuid.UUID(str(current_user.user_id))
            stmt = (
                select(ResidentProfile)
                .options(
                    selectinload(ResidentProfile.village),
                    selectinload(ResidentProfile.roles),
                    selectinload(ResidentProfile.farms).selectinload(Farm.crops),
                )
                .where(ResidentProfile.id == user_uuid)
            )
            res = await db.execute(stmt)
            profile = res.scalars().first()
            if profile:
                resident_name = profile.full_name or resident_name
                if profile.village:
                    village_name = profile.village.name or village_name
                    state_name = profile.village.state or state_name
                if profile.roles:
                    roles = [r.role for r in profile.roles]
                if profile.farms:
                    f = profile.farms[0]
                    land_acres = float(f.land_acres or land_acres)
                    water_source = f.water_source or water_source
                    if f.crops:
                        crop_name = f.crops[0].crop_name or crop_name
        except Exception:
            pass

    if override_roles:
        parsed_roles = [r.strip() for r in override_roles.split(",") if r.strip()]
        if parsed_roles:
            roles = parsed_roles
    if override_land_acres is not None:
        land_acres = override_land_acres
    if override_crop:
        crop_name = override_crop

    return ResidentEligibilityInput(
        user_id=str(current_user.user_id),
        resident_name=resident_name,
        village=village_name,
        state=state_name,
        roles=roles,
        land_acres=land_acres,
        crop_name=crop_name,
        water_source=water_source,
        annual_income_inr=override_income,
    )


@router.get("/recommended", response_model=APIResponse[RecommendedSchemesOut])
async def list_recommended_schemes(
    roles: Optional[str] = Query(None, description="Optional comma-separated role override (e.g. farmer,student)"),
    land_acres: Optional[float] = Query(None, ge=0.0, description="Optional land size override in acres"),
    crop_name: Optional[str] = Query(None, description="Optional active crop override"),
    annual_income_inr: Optional[int] = Query(None, ge=0, description="Optional annual family income in INR"),
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 16 Personalized "For You" Endpoint:
    Evaluates the resident profile against the 25-scheme deterministic rule engine,
    returning Eligible and Potentially Relevant schemes with Why explanations and checklists.
    """
    profile = await resolve_resident_scheme_profile(
        current_user=current_user,
        db=db,
        override_roles=roles,
        override_land_acres=land_acres,
        override_crop=crop_name,
        override_income=annual_income_inr,
    )
    payload = get_recommended_schemes(profile)
    return APIResponse(message="Recommended schemes evaluated successfully", data=payload)


@router.get("", response_model=APIResponse[List[SchemeEvaluatedOut]])
async def list_all_schemes(
    category: Optional[str] = Query(None, description="Filter by category: agriculture, irrigation, livestock, education, livelihood, welfare, credit"),
    government_level: Optional[str] = Query(None, description="Filter by central or state"),
    role: Optional[str] = Query(None, description="Filter by target role: farmer, cattle_owner, student, shg_livelihood, job_seeker"),
    q: Optional[str] = Query(None, description="Keyword search across title, code, department, or description"),
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 16 "Explore" Catalog Endpoint:
    Returns the full 25 Central & State schemes catalog annotated with resident eligibility status.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    items = explore_all_schemes(
        profile=profile,
        category=category,
        government_level=government_level,
        role=role,
        q=q,
    )
    return APIResponse(message="Schemes catalog retrieved successfully", data=items)


@router.get("/saved", response_model=APIResponse[List[SchemeEvaluatedOut]])
async def list_saved_schemes_endpoint(
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 16 "Saved" Schemes Endpoint:
    Returns bookmarked schemes along with their per-document preparation checklist status.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    saved = get_saved_schemes(profile)
    return APIResponse(message="Saved schemes retrieved successfully", data=saved)


@router.get("/tracked", response_model=APIResponse[List[SchemeApplicationOut]])
async def list_tracked_scheme_applications(
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 17 Scheme Application Tracker Endpoint:
    Lists all applications tracked by the resident with 5-stage progress timelines,
    MeeSeva/RBK reference numbers, document readiness counts, and reminder state.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    apps = scheme_tracking_service.list_tracked_applications(
        user_id=str(current_user.user_id),
        resident_name=profile.resident_name,
    )
    return APIResponse(message="Tracked scheme applications retrieved successfully", data=apps)


@router.get("/reminders", response_model=APIResponse[List[SchemeReminderOut]])
async def list_scheme_reminders(
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 17 Scheduled Reminders Endpoint:
    Returns upcoming voice and push deadline reminders for the resident.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    rems = scheme_tracking_service.list_reminders(
        user_id=str(current_user.user_id),
        resident_name=profile.resident_name,
    )
    return APIResponse(message="Scheduled scheme reminders retrieved successfully", data=rems)


@router.delete("/reminders/{reminder_id}", response_model=APIResponse[dict])
async def cancel_scheme_reminder(
    reminder_id: str,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Dismisses or cancels a scheduled scheme deadline reminder.
    """
    cancelled = scheme_tracking_service.cancel_reminder(
        user_id=str(current_user.user_id),
        reminder_id=reminder_id,
    )
    if not cancelled:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Reminder '{reminder_id}' not found",
        )
    return APIResponse(
        message="Scheme reminder cancelled successfully",
        data={"reminder_id": reminder_id, "status": "dismissed"},
    )


@router.post("/{scheme_code}/track", response_model=APIResponse[SchemeApplicationOut])
async def track_scheme_application_endpoint(
    scheme_code: str,
    payload: SchemeTrackRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 17 Application Tracking Endpoint (`POST /v1/schemes/{id}/track`):
    Creates or updates a resident's application lifecycle stage, reference number,
    and submission channel, auto-bookmarking the scheme and logging a progress notification.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    try:
        tracked = scheme_tracking_service.track_application(
            user_id=str(current_user.user_id),
            scheme_identifier=scheme_code,
            payload=payload,
            resident_name=profile.resident_name,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))

    if not tracked:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Scheme '{scheme_code}' not found in catalog",
        )

    if db:
        try:
            user_uuid = uuid.UUID(str(current_user.user_id))
            res = await db.execute(
                select(SchemeApplication).where(
                    SchemeApplication.resident_id == user_uuid,
                    SchemeApplication.scheme_code == tracked.scheme_code,
                )
            )
            row = res.scalars().first()
            if row:
                row.status = tracked.status
                row.reference_number = tracked.reference_number
                row.submission_channel = tracked.submission_channel
                row.notes = tracked.notes
                row.next_step_label = tracked.next_step_label
                row.updated_at = tracked.updated_at
            else:
                db.add(
                    SchemeApplication(
                        resident_id=user_uuid,
                        scheme_code=tracked.scheme_code,
                        status=tracked.status,
                        reference_number=tracked.reference_number,
                        submission_channel=tracked.submission_channel,
                        notes=tracked.notes,
                        next_step_label=tracked.next_step_label,
                    )
                )
            await db.commit()
        except Exception:
            pass

    return APIResponse(
        message=f"Application tracked as '{tracked.status_label}'",
        data=tracked,
    )


@router.post(
    "/{scheme_code}/reminders",
    response_model=APIResponse[SchemeReminderOut],
    status_code=status.HTTP_201_CREATED,
)
async def create_scheme_reminder_endpoint(
    scheme_code: str,
    payload: SchemeReminderCreateRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 17 Set Reminder Endpoint:
    Schedules a localized voice + push reminder ahead of a scheme's deadline and
    returns the generated spoken audio script in Telugu, Hindi, or English.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    reminder = scheme_tracking_service.schedule_reminder(
        user_id=str(current_user.user_id),
        scheme_identifier=scheme_code,
        payload=payload,
        resident_name=profile.resident_name,
    )
    if not reminder:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Scheme '{scheme_code}' not found in catalog",
        )

    if db:
        try:
            user_uuid = uuid.UUID(str(current_user.user_id))
            db.add(
                SchemeReminder(
                    resident_id=user_uuid,
                    scheme_code=reminder.scheme_code,
                    remind_at=reminder.remind_at,
                    days_before_deadline=reminder.days_before_deadline,
                    channel=reminder.channel,
                    language=reminder.language,
                    voice_script=reminder.voice_script,
                    status=reminder.status,
                )
            )
            await db.commit()
        except Exception:
            pass

    return APIResponse(
        message=f"Voice & deadline reminder scheduled for {reminder.scheme_title}",
        data=reminder,
    )


@router.post("/{scheme_code}/save", response_model=APIResponse[SchemeSaveResponseOut])
async def toggle_save_scheme_endpoint(
    scheme_code: str,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Toggles bookmark ("Saved") state for a government scheme.
    """
    result = toggle_save_scheme(user_id=str(current_user.user_id), scheme_code=scheme_code)
    if not result:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Scheme '{scheme_code}' not found in catalog",
        )

    if db:
        try:
            user_uuid = uuid.UUID(str(current_user.user_id))
            s_res = await db.execute(select(Scheme).where(Scheme.scheme_code == scheme_code))
            scheme_row = s_res.scalars().first()
            if scheme_row:
                m_res = await db.execute(
                    select(SchemeMatch).where(
                        SchemeMatch.resident_id == user_uuid,
                        SchemeMatch.scheme_id == scheme_row.id,
                    )
                )
                match_row = m_res.scalars().first()
                if match_row:
                    match_row.is_saved = result.is_saved
                else:
                    db.add(
                        SchemeMatch(
                            resident_id=user_uuid,
                            scheme_id=scheme_row.id,
                            is_saved=result.is_saved,
                            match_status="eligible",
                        )
                    )
                await db.commit()
        except Exception:
            pass

    return APIResponse(message=result.message, data=result)


@router.patch("/{scheme_code}/checklist", response_model=APIResponse[SchemeChecklistResponseOut])
async def update_scheme_checklist_endpoint(
    scheme_code: str,
    payload: SchemeChecklistUpdate,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Updates a resident's required-document readiness checklist for a specific scheme.
    """
    updated = update_document_checklist(
        user_id=str(current_user.user_id),
        scheme_code=scheme_code,
        document_name=payload.document_name,
        checked=payload.checked,
    )
    if not updated:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Scheme '{scheme_code}' not found in catalog",
        )

    if db:
        try:
            user_uuid = uuid.UUID(str(current_user.user_id))
            s_res = await db.execute(select(Scheme).where(Scheme.scheme_code == scheme_code))
            scheme_row = s_res.scalars().first()
            if scheme_row:
                m_res = await db.execute(
                    select(SchemeMatch).where(
                        SchemeMatch.resident_id == user_uuid,
                        SchemeMatch.scheme_id == scheme_row.id,
                    )
                )
                match_row = m_res.scalars().first()
                if match_row:
                    match_row.checked_documents = updated.checked_documents
                else:
                    db.add(
                        SchemeMatch(
                            resident_id=user_uuid,
                            scheme_id=scheme_row.id,
                            checked_documents=updated.checked_documents,
                            is_saved=True,
                        )
                    )
                await db.commit()
        except Exception:
            pass

    return APIResponse(message="Document checklist updated successfully", data=updated)
