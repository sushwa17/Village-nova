from datetime import datetime, timezone
import uuid

from sqlalchemy import Boolean, Column, DateTime, ForeignKey, String, Text
from sqlalchemy.dialects.postgresql import UUID

from app.core.database import Base


class Notification(Base):
    __tablename__ = "notifications"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    resident_id = Column(
        UUID(as_uuid=True),
        ForeignKey("resident_profiles.id", ondelete="CASCADE"),
        nullable=False,
    )
    domain = Column(String(50), nullable=False, default="scheme")  # scheme, village, farm, emergency
    title = Column(String(255), nullable=False)
    body = Column(Text, nullable=False)
    voice_script = Column(Text, nullable=True)
    language = Column(String(16), nullable=False, default="en")
    priority = Column(String(30), nullable=False, default="normal")  # low, normal, high, critical
    related_code = Column(String(100), nullable=True)
    scheduled_for = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    is_read = Column(Boolean, default=False)
    read_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
