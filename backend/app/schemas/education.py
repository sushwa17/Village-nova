"""
VillageNova Week 19 Pydantic v2 Schemas:
Education, Scholarships, Rural Youth Career Tracks, Study Milestones & Daily Practice Quiz.
"""

from datetime import datetime
from typing import Dict, List, Optional
from pydantic import BaseModel, Field


class EducationProfileOut(BaseModel):
    resident_id: str
    learner_name: str
    grade_level: str = Field(
        default="inter_12",
        description="class_10 | inter_12 | iti_diploma | ug_degree | skill_seeker",
    )
    grade_label: str
    target_goal: str
    family_income_inr: int = 150000
    is_girl_student: bool = False
    preferred_language: str = "te"
    study_streak_days: int = 3
    total_xp: int = 120


class EducationProfileUpdateRequest(BaseModel):
    learner_name: Optional[str] = Field(default=None, min_length=1, max_length=120)
    grade_level: Optional[str] = Field(
        default=None,
        description="class_10, inter_12, iti_diploma, ug_degree, skill_seeker",
    )
    target_goal: Optional[str] = Field(default=None, min_length=2, max_length=160)
    family_income_inr: Optional[int] = Field(default=None, ge=0, le=5000000)
    is_girl_student: Optional[bool] = None
    preferred_language: Optional[str] = Field(default=None, description="en, te, hi")


class ScholarshipItemOut(BaseModel):
    code: str
    title: str
    title_te: str
    provider: str
    category: str  # merit, state_epass, technical_girls, agri_diploma, skill_stipend, loan_subsidy
    benefit_label: str
    benefit_inr: int
    deadline_label: str
    days_left: int
    eligible_grades: List[str]
    max_income_inr: int
    girls_only: bool = False
    eligibility_match_score: int  # 0-100
    is_eligible: bool = True
    match_reasons: List[str] = Field(default_factory=list)
    required_documents: List[str] = Field(default_factory=list)
    official_url: str
    is_bookmarked: bool = False
    reminder_scheduled: bool = False


class ScholarshipBookmarkOut(BaseModel):
    scholarship_code: str
    title: str
    is_bookmarked: bool
    total_bookmarked: int


class ScholarshipReminderRequest(BaseModel):
    days_before_deadline: int = Field(default=7, ge=1, le=60)
    language: str = Field(default="te", description="te, hi, en")
    channel: str = Field(default="push_and_voice")


class ScholarshipReminderOut(BaseModel):
    reminder_id: str
    scholarship_code: str
    scholarship_title: str
    language: str
    channel: str
    voice_script: str
    voice_script_english: str
    notification_title: str
    notification_body: str
    created_at: datetime


class CareerTrackItemOut(BaseModel):
    code: str
    title: str
    title_te: str
    category: str  # agri_polytechnic, rural_iti, dairy_tech, govt_exams, digital_skills
    duration_label: str
    fee_or_stipend: str
    provider: str
    next_intake_label: str
    target_grades: List[str]
    highlights: List[str] = Field(default_factory=list)
    official_url: str


class LearningMilestoneOut(BaseModel):
    id: str
    track_code: str
    title: str
    title_te: str
    category: str
    estimated_minutes: int
    xp_reward: int
    completed: bool = False


class MilestoneToggleOut(BaseModel):
    milestone: LearningMilestoneOut
    completed_count: int
    total_count: int
    total_xp: int
    progress_percentage: int


class QuizQuestionOut(BaseModel):
    id: str
    subject: str
    question_en: str
    question_te: str
    options_en: List[str]
    options_te: List[str]


class QuizSubmitRequest(BaseModel):
    answers: Dict[str, int] = Field(
        ...,
        description="Map of question_id -> chosen 0-based option index",
    )


class QuizQuestionFeedbackOut(BaseModel):
    question_id: str
    chosen_index: int
    correct_index: int
    is_correct: bool
    explanation_en: str
    explanation_te: str


class QuizSubmitResponse(BaseModel):
    score: int
    total_questions: int
    percentage: int
    xp_earned: int
    total_xp: int
    study_streak_days: int
    encouragement_en: str
    encouragement_te: str
    feedback: List[QuizQuestionFeedbackOut] = Field(default_factory=list)


class EducationDashboardOut(BaseModel):
    profile: EducationProfileOut
    matched_scholarships: List[ScholarshipItemOut] = Field(default_factory=list)
    eligible_scholarships_count: int = 0
    bookmarked_count: int = 0
    career_tracks: List[CareerTrackItemOut] = Field(default_factory=list)
    study_milestones: List[LearningMilestoneOut] = Field(default_factory=list)
    completed_milestones_count: int = 0
    total_milestones_count: int = 0
    milestone_progress_pct: int = 0
    daily_quiz: List[QuizQuestionOut] = Field(default_factory=list)
    latest_quiz_score_pct: Optional[int] = None
    mentor_tip_en: str
    mentor_tip_te: str
