from datetime import datetime, timezone
import uuid

from sqlalchemy import Column, Date, DateTime, ForeignKey, Integer, Numeric, String, Text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from app.core.database import Base


class LivestockProfile(Base):
    __tablename__ = "livestock_profiles"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    resident_id = Column(
        UUID(as_uuid=True),
        ForeignKey("resident_profiles.id", ondelete="CASCADE"),
        nullable=False,
    )
    animal_name = Column(String(120), nullable=False)
    tag_number = Column(String(100), nullable=True)  # Bharat Pashudhan / NDDB Ear-Tag UID
    species = Column(String(50), nullable=False, default="buffalo")  # buffalo, cow, goat, sheep, ox
    breed = Column(String(100), nullable=True)
    age_months = Column(Integer, nullable=False, default=36)
    weight_kg = Column(Numeric(6, 2), nullable=True)
    lactation_stage = Column(String(50), nullable=False, default="milking")  # milking, dry, pregnant, calf, working
    daily_milk_target_liters = Column(Numeric(5, 2), default=0.0)
    health_status = Column(String(40), nullable=False, default="healthy")  # healthy, watch, treatment
    notes = Column(Text, nullable=True)
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at = Column(
        DateTime(timezone=True),
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
    )

    resident = relationship("ResidentProfile", back_populates="livestock_profiles")
    records = relationship("LivestockRecord", back_populates="livestock", cascade="all, delete-orphan")


class LivestockRecord(Base):
    __tablename__ = "livestock_records"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    livestock_id = Column(
        UUID(as_uuid=True),
        ForeignKey("livestock_profiles.id", ondelete="CASCADE"),
        nullable=False,
    )
    resident_id = Column(
        UUID(as_uuid=True),
        ForeignKey("resident_profiles.id", ondelete="CASCADE"),
        nullable=False,
    )
    record_type = Column(String(50), nullable=False)  # milk_yield, vaccination, deworming, vet_visit, feed_log
    title = Column(String(200), nullable=False)
    milk_liters = Column(Numeric(6, 2), nullable=True)
    fat_percentage = Column(Numeric(4, 2), nullable=True)
    milking_session = Column(String(20), nullable=True)  # morning, evening, daily_total
    vaccine_code = Column(String(60), nullable=True)
    vaccine_name = Column(String(120), nullable=True)
    dose_notes = Column(Text, nullable=True)
    cost_inr = Column(Numeric(10, 2), default=0.0)
    recorded_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    next_due_date = Column(Date, nullable=True)
    status = Column(String(40), nullable=False, default="completed")  # scheduled, due_soon, completed, overdue
    created_at = Column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

    livestock = relationship("LivestockProfile", back_populates="records")
