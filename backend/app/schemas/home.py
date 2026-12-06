from pydantic import BaseModel, Field
from typing import List, Optional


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
    condition: str = "Partly Cloudy"
    humidity_pct: int = 65
    wind_speed_kmh: float = 10.0
    rain_prob_pct: int = 10
    spray_action: str = "SPRAY_ALLOWED"
    best_spray_window: str = "Today 6:30 AM - 10:00 AM"
    source: str = "Open-Meteo Live Forecast Grid"
    is_live: bool = True


class HomeDashboardPayload(BaseModel):
    greeting: str
    resident_name: str
    location_label: str
    village_id: Optional[str] = None
    village_name: str = "Guntur"
    district: str = "Guntur"
    state: str = "Andhra Pradesh"
    preferred_language: str = "en"
    active_crop: str = "Paddy"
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
