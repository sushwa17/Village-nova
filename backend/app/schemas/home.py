from pydantic import BaseModel, Field
from typing import List


class TodayActionItem(BaseModel):
    id: str
    title: str
    tag: str
    action_type: str  # log_activity, check_soil, inspect_leaves, photo_observation
    completed: bool = False


class ProgressSummary(BaseModel):
    completed: int
    total: int
    percentage: int


class WeatherSummary(BaseModel):
    headline: str
    temperature_c: float
    rainfall_mm: float
    advisory: str


class HomeDashboardPayload(BaseModel):
    greeting: str
    resident_name: str
    location_label: str
    active_crop: str = "Soybean"
    weather: WeatherSummary
    today_actions: List[TodayActionItem] = Field(default_factory=list)
    progress: ProgressSummary
    village_updates_count: int = 0
    scheme_matches_count: int = 0
    tracked_schemes_count: int = 0
    unread_notifications_count: int = 0
    livestock_count: int = 0
    today_milk_liters: float = 0.0
    due_vaccinations_count: int = 0
    scholarship_matches_count: int = 0
    study_streak_days: int = 0
    completed_study_milestones: int = 0
    total_study_milestones: int = 0
