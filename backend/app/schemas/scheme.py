from datetime import date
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
    is_saved: bool = False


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
