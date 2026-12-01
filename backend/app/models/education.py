import uuid
from datetime import datetime, date
from typing import Optional

from sqlalchemy import String, Integer, Boolean, DateTime, Date, ForeignKey, Index
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class EducationProfile(Base):
    """
    Week 19 Education & Rural Youth Profile linked to a resident household.
    Tracks grade level, exam/career goal, income bracket, study streak, and XP.
    """
    __tablename__ = "education_profiles"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    resident_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("resident_profiles.id", ondelete="CASCADE"),
        unique=True,
        nullable=False,
    )
    learner_name: Mapped[str] = mapped_column(String(120), nullable=False)
    grade_level: Mapped[str] = mapped_column(String(50), default="inter_12", nullable=False)
    target_goal: Mapped[str] = mapped_column(String(160), default="Agri-Polytechnic & Scholarships", nullable=False)
    family_income_inr: Mapped[int] = mapped_column(Integer, default=150000, nullable=False)
    is_girl_student: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    preferred_language: Mapped[str] = mapped_column(String(12), default="te", nullable=False)
    study_streak_days: Mapped[int] = mapped_column(Integer, default=3, nullable=False)
    total_xp: Mapped[int] = mapped_column(Integer, default=120, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow)

    __table_args__ = (
        Index("idx_education_profiles_resident", "resident_id"),
    )


class LearningMilestone(Base):
    """Personalized study, skill, or scholarship preparation milestone."""
    __tablename__ = "learning_milestones"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    resident_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("resident_profiles.id", ondelete="CASCADE"),
        nullable=False,
    )
    track_code: Mapped[str] = mapped_column(String(80), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    category: Mapped[str] = mapped_column(String(60), default="scholarship_prep", nullable=False)
    xp_reward: Mapped[int] = mapped_column(Integer, default=25, nullable=False)
    is_completed: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    completed_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow)

    __table_args__ = (
        Index("idx_learning_milestones_resident_track", "resident_id", "track_code", "is_completed"),
    )


class EducationQuizAttempt(Base):
    """Records a resident's daily bilingual practice quiz score & XP earned."""
    __tablename__ = "education_quiz_attempts"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    resident_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True),
        ForeignKey("resident_profiles.id", ondelete="CASCADE"),
        nullable=False,
    )
    quiz_date: Mapped[date] = mapped_column(Date, default=date.today, nullable=False)
    score: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    total_questions: Mapped[int] = mapped_column(Integer, default=3, nullable=False)
    xp_earned: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=datetime.utcnow)

    __table_args__ = (
        Index("idx_education_quiz_resident_date", "resident_id", "quiz_date"),
    )
