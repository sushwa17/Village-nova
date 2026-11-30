"""
VillageNova Week 18 Pydantic Schemas: My Livestock Space, Dairy Milk Yield Ledger,
Vaccination Schedules & Multilingual Voice Reminders.
"""

from datetime import date, datetime
from typing import List, Optional
from pydantic import BaseModel, Field


class LivestockCreateRequest(BaseModel):
    animal_name: str = Field(..., min_length=1, max_length=120, description="Animal name, e.g. Lakshmi, Gauri")
    species: str = Field(default="buffalo", description="buffalo, cow, goat, sheep, ox")
    breed: Optional[str] = Field(default=None, max_length=100)
    tag_number: Optional[str] = Field(default=None, max_length=60, description="Bharat Pashudhan 12-digit ear tag")
    age_months: int = Field(default=36, ge=1, le=300)
    weight_kg: Optional[float] = Field(default=None, ge=1.0, le=1500.0)
    lactation_stage: str = Field(default="milking", description="milking, dry, pregnant, calf, working")
    daily_milk_target_liters: float = Field(default=8.0, ge=0.0, le=60.0)
    health_status: str = Field(default="healthy", max_length=40)
    notes: Optional[str] = Field(default=None, max_length=500)


class VaccinationScheduleItemOut(BaseModel):
    id: str
    livestock_id: str
    animal_name: str
    species: str
    vaccine_code: str
    vaccine_name: str
    disease_protected: str
    recommended_window: str
    due_date: date
    days_until_due: int
    status: str  # overdue, due_soon, upcoming
    is_free_nadcp: bool = True
    administration_notes: str
    last_completed_date: Optional[date] = None


class MilkYieldLogRequest(BaseModel):
    livestock_id: Optional[str] = None
    milk_liters: float = Field(..., gt=0.0, le=60.0)
    milking_session: str = Field(default="morning", description="morning, evening, daily_total")
    fat_percentage: Optional[float] = Field(default=None, ge=1.5, le=14.0)
    notes: Optional[str] = Field(default=None, max_length=300)


class MilkYieldEntryOut(BaseModel):
    id: str
    livestock_id: str
    animal_name: str
    species: str
    milk_liters: float
    fat_percentage: Optional[float] = None
    milking_session: str
    estimated_payout_inr: float
    recorded_at: datetime
    notes: Optional[str] = None


class LivestockHealthRecordRequest(BaseModel):
    record_type: str = Field(
        default="vaccination",
        description="vaccination, deworming, vet_visit, feed_log, milk_yield",
    )
    title: str = Field(..., min_length=1, max_length=200)
    vaccine_code: Optional[str] = Field(default=None, max_length=50)
    vaccine_name: Optional[str] = Field(default=None, max_length=150)
    dose_notes: Optional[str] = Field(default=None, max_length=400)
    cost_inr: float = Field(default=0.0, ge=0.0)
    next_due_date: Optional[date] = None


class LivestockRecordOut(BaseModel):
    id: str
    livestock_id: str
    animal_name: str
    record_type: str
    title: str
    vaccine_code: Optional[str] = None
    vaccine_name: Optional[str] = None
    dose_notes: Optional[str] = None
    cost_inr: float = 0.0
    recorded_at: datetime
    next_due_date: Optional[date] = None
    status: str = "completed"


class LivestockReminderRequest(BaseModel):
    vaccine_code: Optional[str] = Field(default=None, max_length=50)
    language: str = Field(default="te", description="Voice script language: te, hi, en")
    channel: str = Field(default="push_and_voice", description="push_and_voice, voice, push, sms")


class LivestockReminderOut(BaseModel):
    notification_id: str
    livestock_id: str
    animal_name: str
    vaccine_code: str
    vaccine_name: str
    due_date: date
    days_until_due: int
    language: str
    channel: str
    voice_script: str
    voice_script_english: str
    notification_title: str
    notification_body: str


class LivestockAnimalOut(BaseModel):
    id: str
    animal_name: str
    tag_number: Optional[str] = None
    species: str
    breed: str
    age_months: int
    weight_kg: Optional[float] = None
    lactation_stage: str
    daily_milk_target_liters: float
    today_milk_liters: float
    health_status: str
    next_vaccine_name: Optional[str] = None
    next_vaccine_due_date: Optional[date] = None
    next_vaccine_status: Optional[str] = None
    notes: Optional[str] = None
    created_at: datetime


class LivestockSpaceDashboardOut(BaseModel):
    herd_size: int
    milking_animals_count: int
    today_total_milk_liters: float
    weekly_milk_liters: float
    estimated_daily_dairy_income_inr: float
    due_vaccinations_count: int
    vet_helpline: str = "1962"
    seasonal_feed_summary: str
    animals: List[LivestockAnimalOut] = Field(default_factory=list)
    vaccination_schedule: List[VaccinationScheduleItemOut] = Field(default_factory=list)
    recent_milk_logs: List[MilkYieldEntryOut] = Field(default_factory=list)
    recent_health_records: List[LivestockRecordOut] = Field(default_factory=list)
