from datetime import date, datetime
from typing import List, Optional
from pydantic import BaseModel, ConfigDict, Field


class SchemeEligibilityRules(BaseModel):
    """Deterministic rule parameters validated against resident profile."""

    required_roles: List[str] = Field(default_factory=list)
    max_land_acres: Optional[float] = None
    min_land_acres: Optional[float] = None
    eligible_crops: List[str] = Field(default_factory=list)
    water_sources: List[str] = Field(default_factory=list)
    states: List[str] = Field(default_factory=list)
    max_annual_income_inr: Optional[int] = None
    requires_income_or_category_proof: bool = False


class ResidentEligibilityInput(BaseModel):
    """Normalized resident context passed into the deterministic scheme evaluator."""

    user_id: str
    resident_name: str = "Ravi"
    village: str = "Ananthagiri"
    state: str = "Telangana"
    roles: List[str] = Field(default_factory=lambda: ["farmer"])
    land_acres: float = 2.5
    crop_name: str = "Soybean"
    water_source: str = "borewell"
    annual_income_inr: Optional[int] = None


class SchemeEvaluatedOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    scheme_code: str
    title: str
    department: str
    category: str  # agriculture, irrigation, livestock, education, livelihood, welfare, credit
    government_level: str  # central, state
    state: str = "All India"
    benefit_summary: str
    estimated_annual_value_inr: int = 0
    description: str
    target_roles: List[str] = Field(default_factory=list)
    eligibility_status: str  # eligible, potentially_eligible, not_eligible
    match_score: int = 0
    why_recommended: str
    match_reasons: List[str] = Field(default_factory=list)
    missing_verifications: List[str] = Field(default_factory=list)
    required_documents: List[str] = Field(default_factory=list)
    checked_documents: List[str] = Field(default_factory=list)
    documents_ready_count: int = 0
    documents_total_count: int = 0
    application_mode: str = "Online / MeeSeva / RBK"
    official_portal_url: Optional[str] = None
    deadline: Optional[date] = None
    deadline_label: Optional[str] = None
    days_until_deadline: Optional[int] = None
    is_saved: bool = False
    tracking_status: Optional[str] = None
    tracking_reference: Optional[str] = None
    has_active_reminder: bool = False


class RecommendedSchemesOut(BaseModel):
    resident_name: str
    village: str
    roles: List[str]
    land_acres: float
    active_crop: str
    eligible_count: int
    potentially_eligible_count: int
    saved_count: int
    total_catalog_count: int
    estimated_annual_benefit_inr: int
    benefit_headline: str
    recommended: List[SchemeEvaluatedOut] = Field(default_factory=list)


class SchemeSaveResponseOut(BaseModel):
    scheme_code: str
    is_saved: bool
    saved_count: int
    message: str


class SchemeChecklistUpdate(BaseModel):
    document_name: str = Field(..., min_length=1, max_length=200)
    checked: bool = True


class SchemeChecklistResponseOut(BaseModel):
    scheme_code: str
    checked_documents: List[str]
    documents_ready_count: int
    documents_total_count: int
    all_documents_ready: bool


# --- Week 17: Scheme Application Tracker & Voice Reminders Schemas ---


class SchemeTrackRequest(BaseModel):
    status: str = Field(
        default="preparing_docs",
        description="Application stage: preparing_docs, submitted, under_verification, approved, disbursed",
    )
    reference_number: Optional[str] = Field(default=None, max_length=120)
    submission_channel: Optional[str] = Field(default=None, max_length=120)
    notes: Optional[str] = Field(default=None, max_length=500)


class SchemeTimelineStepOut(BaseModel):
    step_key: str
    label: str
    completed: bool
    is_current: bool


class SchemeApplicationOut(BaseModel):
    id: str
    scheme_code: str
    scheme_title: str
    department: str
    benefit_summary: str
    status: str
    status_label: str
    progress_percent: int
    reference_number: Optional[str] = None
    submission_channel: str
    notes: Optional[str] = None
    next_step_label: str
    deadline: Optional[date] = None
    deadline_label: Optional[str] = None
    days_until_deadline: Optional[int] = None
    documents_ready_count: int = 0
    documents_total_count: int = 0
    required_documents: List[str] = Field(default_factory=list)
    checked_documents: List[str] = Field(default_factory=list)
    timeline_steps: List[SchemeTimelineStepOut] = Field(default_factory=list)
    has_active_reminder: bool = False
    next_reminder_at: Optional[datetime] = None
    updated_at: datetime


class SchemeReminderCreateRequest(BaseModel):
    days_before_deadline: int = Field(default=7, ge=1, le=90)
    remind_at: Optional[datetime] = None
    channel: str = Field(default="push_and_voice", description="push, voice, sms, push_and_voice")
    language: str = Field(default="te", description="Localized voice script language: te, hi, en")
    custom_note: Optional[str] = Field(default=None, max_length=300)


class SchemeReminderOut(BaseModel):
    id: str
    scheme_code: str
    scheme_title: str
    remind_at: datetime
    days_before_deadline: int
    channel: str
    language: str
    voice_script: str
    voice_script_english: str
    notification_title: str
    notification_body: str
    status: str = "scheduled"
    created_at: datetime
