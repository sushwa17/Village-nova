from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.v1.scheme import resolve_resident_scheme_profile
from app.core.database import get_db
from app.core.security import AuthenticatedResident, get_current_user
from app.schemas.common import APIResponse
from app.schemas.notification import (
    DeadlineAlertsGenerateOut,
    DeadlineAlertsGenerateRequest,
    NotificationInboxOut,
    NotificationItemOut,
)
from app.services.reminders import scheme_tracking_service

router = APIRouter(prefix="/notifications", tags=["Notifications & Voice Reminders"])


@router.get("", response_model=APIResponse[NotificationInboxOut])
async def get_notification_inbox(
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 17 Resident Notification Inbox:
    Returns scheme deadline alerts, localized voice reminder scripts, village emergency alerts,
    and active scheduled reminders.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    inbox = scheme_tracking_service.get_inbox(
        user_id=str(current_user.user_id),
        resident_name=profile.resident_name,
    )
    return APIResponse(message="Notifications retrieved successfully", data=inbox)


@router.patch("/{notification_id}/read", response_model=APIResponse[NotificationItemOut])
async def mark_notification_read_endpoint(
    notification_id: str,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Marks a specific notification as read."""
    updated = scheme_tracking_service.mark_notification_read(
        user_id=str(current_user.user_id),
        notification_id=notification_id,
    )
    if not updated:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Notification '{notification_id}' not found",
        )
    return APIResponse(message="Notification marked as read", data=updated)


@router.post("/read-all", response_model=APIResponse[dict])
async def mark_all_notifications_read_endpoint(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Marks all notifications in the resident's inbox as read."""
    count = scheme_tracking_service.mark_all_read(user_id=str(current_user.user_id))
    return APIResponse(
        message="All notifications marked as read",
        data={"marked_read_count": count},
    )


@router.post("/generate-deadline-alerts", response_model=APIResponse[DeadlineAlertsGenerateOut])
async def generate_deadline_alerts_endpoint(
    payload: DeadlineAlertsGenerateRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Team C Week 17 AI Notification & Voice Reminder Generator:
    Scans the resident's eligible government schemes for upcoming deadlines, creates
    prioritized notifications, and generates localized Telugu/Hindi/English spoken reminders.
    """
    profile = await resolve_resident_scheme_profile(current_user=current_user, db=db)
    generated = scheme_tracking_service.generate_deadline_alerts(
        profile=profile,
        language=payload.language,
        within_days=payload.within_days,
    )
    return APIResponse(
        message=f"Generated {generated.generated_count} upcoming scheme deadline alerts",
        data=generated,
    )
