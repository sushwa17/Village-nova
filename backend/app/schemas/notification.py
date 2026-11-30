from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, Field

from app.schemas.scheme import SchemeReminderOut


class NotificationItemOut(BaseModel):
    id: str
    domain: str  # scheme, village, farm, emergency
    title: str
    body: str
    voice_script: Optional[str] = None
    language: str = "en"
    priority: str = "normal"  # low, normal, high, critical
    related_code: Optional[str] = None
    scheduled_for: datetime
    is_read: bool = False
    created_at: datetime


class NotificationInboxOut(BaseModel):
    unread_count: int
    total_count: int
    upcoming_reminders_count: int
    notifications: List[NotificationItemOut] = Field(default_factory=list)
    reminders: List[SchemeReminderOut] = Field(default_factory=list)


class DeadlineAlertsGenerateRequest(BaseModel):
    language: str = Field(default="te", description="Target language for voice reminder scripts: te, hi, en")
    within_days: int = Field(default=120, ge=1, le=365)


class DeadlineAlertsGenerateOut(BaseModel):
    generated_count: int
    language: str
    voice_digest: str
    notifications: List[NotificationItemOut] = Field(default_factory=list)
