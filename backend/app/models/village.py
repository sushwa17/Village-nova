from sqlalchemy import Column, String, Boolean, DateTime, ForeignKey, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
from datetime import datetime, timezone
import uuid

from app.core.database import Base


class VillageUpdate(Base):
    __tablename__ = "village_updates"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    village_id = Column(UUID(as_uuid=True), ForeignKey("villages.id", ondelete="CASCADE"), nullable=False)
    author_id = Column(UUID(as_uuid=True), ForeignKey("resident_profiles.id", ondelete="SET NULL"), nullable=True)
    category = Column(String(50), nullable=False)  # panchayat, agriculture, education, health, emergency, community
    title = Column(String(255), nullable=False)
    content = Column(Text, nullable=False)
    is_emergency = Column(Boolean, default=False)
    is_verified = Column(Boolean, default=True)
    author_name = Column(String(120), default="Panchayat Secretary")
    author_role = Column(String(120), default="Gram Panchayat Admin")
    summary_en = Column(Text, nullable=True)
    summary_te = Column(Text, nullable=True)
    action_required = Column(Text, nullable=True)
    deadline_label = Column(String(120), nullable=True)
    alert_priority = Column(String(30), default="normal")
    push_dispatched_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

    village = relationship("Village", back_populates="updates")
