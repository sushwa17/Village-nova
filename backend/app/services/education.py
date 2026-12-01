"""
VillageNova Week 19 Service:
Education, Scholarships & Rural Youth Career Hub (My Learning / Education Specialist).
Provides deterministic scholarship eligibility scoring, rural youth skill/career tracks,
interactive study milestone tracking, bilingual daily practice quizzes, and localized
Telugu/Hindi/English scholarship deadline voice reminders.
"""

from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple
import uuid

from app.schemas.education import (
    CareerTrackItemOut,
    EducationDashboardOut,
    EducationProfileOut,
    EducationProfileUpdateRequest,
    LearningMilestoneOut,
    MilestoneToggleOut,
    QuizQuestionFeedbackOut,
    QuizQuestionOut,
    QuizSubmitRequest,
    QuizSubmitResponse,
    ScholarshipBookmarkOut,
    ScholarshipItemOut,
    ScholarshipReminderOut,
    ScholarshipReminderRequest,
)
from app.schemas.notification import NotificationItemOut
from app.services.reminders import scheme_tracking_service


GRADE_LABELS: Dict[str, str] = {
    "class_10": "Class 10 / SSC",
    "inter_12": "Inter / Class 12",
    "iti_diploma": "ITI / Agri-Polytechnic",
    "ug_degree": "UG / Degree Student",
    "skill_seeker": "Rural Youth / Job Seeker",
}


# Curated Official Indian & Telangana Rural Scholarship Catalog (2026-27)
SCHOLARSHIP_CATALOG: List[Dict[str, Any]] = [
    {
        "code": "ts_epass_postmatric",
        "title": "Telangana ePASS Post-Matric Scholarship (RTF & MTF)",
        "title_te": "తెలంగాణ ePASS పోస్ట్-మెట్రిక్ స్కాలర్‌షిప్",
        "provider": "Telangana Welfare Departments (ePASS)",
        "category": "state_epass",
        "benefit_label": "Full Tuition Fee + ₹5,500–₹20,000/yr",
        "benefit_inr": 25000,
        "deadline_label": "31 Dec 2026",
        "days_left": 29,
        "eligible_grades": ["inter_12", "iti_diploma", "ug_degree"],
        "max_income_inr": 200000,
        "girls_only": False,
        "required_documents": [
            "SSC Marks Memo",
            "Income Certificate (MeeSeva)",
            "Caste / Community Certificate",
            "Bonafide Certificate",
            "Aadhaar-linked Bank Passbook",
        ],
        "official_url": "https://telanganaepass.cgg.gov.in",
    },
    {
        "code": "icar_agri_diploma",
        "title": "PJTSAU / ICAR Rural Agriculture Polytechnic Stipend",
        "title_te": "PJTSAU వ్యవసాయ పాలిటెక్నిక్ స్టైపెండ్",
        "provider": "PJTSAU Telangana & ICAR",
        "category": "agri_diploma",
        "benefit_label": "₹12,000/yr + Rural Hostel Seat",
        "benefit_inr": 12000,
        "deadline_label": "15 Jan 2027",
        "days_left": 44,
        "eligible_grades": ["class_10", "inter_12", "iti_diploma"],
        "max_income_inr": 300000,
        "girls_only": False,
        "required_documents": [
            "10th / SSC Pass Memo (Rural School Certificate)",
            "POLYCET / AGRIPOLYCET Rank Card",
            "Parent Pattadar Passbook (Farmer Quota 40%)",
            "Aadhaar Card",
        ],
        "official_url": "https://pjtsau.edu.in",
    },
    {
        "code": "pm_yasasvi",
        "title": "PM-YASASVI Top Class School & College Scholarship",
        "title_te": "PM-YASASVI మెరిట్ స్కాలర్‌షిప్",
        "provider": "Ministry of Social Justice & Empowerment",
        "category": "merit",
        "benefit_label": "₹75,000 – ₹1,25,000 / year",
        "benefit_inr": 75000,
        "deadline_label": "20 Jan 2027",
        "days_left": 49,
        "eligible_grades": ["class_10", "inter_12", "ug_degree"],
        "max_income_inr": 250000,
        "girls_only": False,
        "required_documents": [
            "OBC / EBC / DNT Certificate",
            "Family Income Certificate (<= ₹2.5 Lakh)",
            "Previous Year Marksheet",
            "NSP OTR Registration ID",
        ],
        "official_url": "https://scholarships.gov.in",
    },
    {
        "code": "aicte_pragati_girls",
        "title": "AICTE Pragati Scholarship for Girl Students",
        "title_te": "బాలికల AICTE ప్రగతి టెక్నికల్ స్కాలర్‌షిప్",
        "provider": "AICTE, Ministry of Education",
        "category": "technical_girls",
        "benefit_label": "₹50,000 / year (Tuition + Books + Laptop)",
        "benefit_inr": 50000,
        "deadline_label": "10 Jan 2027",
        "days_left": 39,
        "eligible_grades": ["inter_12", "iti_diploma", "ug_degree"],
        "max_income_inr": 800000,
        "girls_only": True,
        "required_documents": [
            "Technical Diploma / Degree Admission Letter",
            "Family Income Certificate (<= ₹8 Lakh)",
            "Aadhaar & Bank Account",
            "10th / 12th Marksheet",
        ],
        "official_url": "https://scholarships.gov.in",
    },
    {
        "code": "nmms_rural_merit",
        "title": "National Means-cum-Merit Scholarship (NMMS)",
        "title_te": "జాతీయ మెరిట్ స్కాలర్‌షిప్ (NMMS)",
        "provider": "Ministry of Education (NSP)",
        "category": "merit",
        "benefit_label": "₹12,000 / year (₹1,000/month)",
        "benefit_inr": 12000,
        "deadline_label": "25 Dec 2026",
        "days_left": 23,
        "eligible_grades": ["class_10", "inter_12"],
        "max_income_inr": 350000,
        "girls_only": False,
        "required_documents": [
            "Government / Aided School Bonafide",
            "Previous Class Marks (>= 55%)",
            "Parental Income Certificate (<= ₹3.5 Lakh)",
            "NSP One-Time Registration (OTR)",
        ],
        "official_url": "https://scholarships.gov.in",
    },
    {
        "code": "pmkvy_skill_stipend",
        "title": "PMKVY 4.0 Rural Youth & Agri-Drone Skill Training",
        "title_te": "PMKVY 4.0 గ్రామీణ యువత & అగ్రి-డ్రోన్ శిక్షణ",
        "provider": "NSDC & Ministry of Skill Development",
        "category": "skill_stipend",
        "benefit_label": "100% Free Training + ₹5,000 Toolkit & Cert",
        "benefit_inr": 5000,
        "deadline_label": "Rolling Monthly Batch",
        "days_left": 18,
        "eligible_grades": ["class_10", "inter_12", "iti_diploma", "ug_degree", "skill_seeker"],
        "max_income_inr": 600000,
        "girls_only": False,
        "required_documents": [
            "Aadhaar Card",
            "Bank Passbook",
            "10th Pass / School Leaving Certificate",
        ],
        "official_url": "https://www.skillindiadigital.gov.in",
    },
    {
        "code": "nsp_prematric_rural",
        "title": "NSP Pre-Matric Scholarship for Rural Students",
        "title_te": "NSP ప్రీ-మెట్రిక్ గ్రామీణ స్కాలర్‌షిప్",
        "provider": "National Scholarship Portal (Govt. of India)",
        "category": "merit",
        "benefit_label": "₹3,500 – ₹7,000 / year (Day & Hostel)",
        "benefit_inr": 6000,
        "deadline_label": "28 Dec 2026",
        "days_left": 26,
        "eligible_grades": ["class_10"],
        "max_income_inr": 250000,
        "girls_only": False,
        "required_documents": [
            "School Bonafide Certificate",
            "Income & Community Certificate",
            "Aadhaar-seeded Bank Account",
        ],
        "official_url": "https://scholarships.gov.in",
    },
    {
        "code": "pm_vidyalaxmi_subsidy",
        "title": "PM-Vidyalaxmi Interest Subsidy for Higher Studies",
        "title_te": "PM-విద్యాలక్ష్మి ఉన్నత విద్యా వడ్డీ రాయితీ",
        "provider": "Department of Higher Education, GoI",
        "category": "loan_subsidy",
        "benefit_label": "3%–100% Interest Subvention (Collateral-Free)",
        "benefit_inr": 40000,
        "deadline_label": "Open Year-Round",
        "days_left": 60,
        "eligible_grades": ["inter_12", "ug_degree"],
        "max_income_inr": 800000,
        "girls_only": False,
        "required_documents": [
            "QHEI Admission Offer Letter",
            "Family Income Certificate (<= ₹8 Lakh)",
            "Aadhaar & PAN Card",
        ],
        "official_url": "https://pmvidyalaxmi.co.in",
    },
]


# Rural Youth Skill & Career Pathways Catalog
CAREER_TRACKS: List[Dict[str, Any]] = [
    {
        "code": "pjtsau_agri_polytechnic",
        "title": "PJTSAU 2-Year Agricultural Polytechnic Diploma",
        "title_te": "PJTSAU 2 ఏళ్ల వ్యవసాయ పాలిటెక్నిక్ డిప్లొమా",
        "category": "agri_polytechnic",
        "duration_label": "2 Years (4 Semesters)",
        "fee_or_stipend": "40% Farmer Quota • Low Govt Fee + ePASS Eligible",
        "provider": "PJTSAU Telangana",
        "next_intake_label": "TS POLYCET • May 2027",
        "target_grades": ["class_10", "inter_12"],
        "highlights": [
            "Direct eligibility for Village Agricultural Extension Officer (AEO) posts",
            "Hands-on seed production, drip irrigation & soil health lab training",
            "40% seats reserved specifically for rural farming families",
        ],
        "official_url": "https://pjtsau.edu.in",
    },
    {
        "code": "agri_drone_soil_iti",
        "title": "Agri-Drone Pilot & Soil Testing Technician (PMKVY)",
        "title_te": "అగ్రి-డ్రోన్ పైలట్ & మట్టి పరీక్ష టెక్నీషియన్",
        "category": "rural_iti",
        "duration_label": "6 Weeks – 6 Months",
        "fee_or_stipend": "Free under PMKVY 4.0 • Earn ₹18,000–₹35,000/mo",
        "provider": "Skill India Digital & DGCA RPTO",
        "next_intake_label": "Monthly Batch (Vikarabad / Hyderabad)",
        "target_grades": ["class_10", "inter_12", "iti_diploma", "skill_seeker"],
        "highlights": [
            "DGCA-certified agricultural spraying drone license",
            "Eligible for 80% Drone Didi / Custom Hiring Center bank subsidy",
            "High Kharif & Rabi village service demand",
        ],
        "official_url": "https://www.skillindiadigital.gov.in",
    },
    {
        "code": "dairy_vet_assistant",
        "title": "Dairy Technology & Animal Husbandry Diploma",
        "title_te": "డెయిరీ టెక్నాలజీ & పశువైద్య సహాయక డిప్లొమా",
        "category": "dairy_tech",
        "duration_label": "2 Years Diploma",
        "fee_or_stipend": "Govt Polytechnic Fee • Vijaya Dairy & MVU Jobs",
        "provider": "PVNRTVU Telangana",
        "next_intake_label": "TS POLYCET • May 2027",
        "target_grades": ["class_10", "inter_12", "iti_diploma"],
        "highlights": [
            "Careers in 1962 Mobile Vet Units, dairy cooperatives & feed labs",
            "Covers clean milk testing, AI breeding & cattle nutrition",
        ],
        "official_url": "https://tsvu.nic.in",
    },
    {
        "code": "tspsc_rural_exams",
        "title": "TSPSC Group-4, DSC & Gram Panchayat Secretary Prep",
        "title_te": "TSPSC గ్రూప్-4, DSC & పంచాయతీ సెక్రటరీ శిక్షణ",
        "category": "govt_exams",
        "duration_label": "16-Week Structured Plan",
        "fee_or_stipend": "Free BC/SC/ST Study Circle Coaching + Mock Tests",
        "provider": "Telangana Study Circles & Digital Library",
        "next_intake_label": "Weekly Sunday Mock Tests",
        "target_grades": ["inter_12", "ug_degree", "skill_seeker"],
        "highlights": [
            "Daily Telugu & English General Studies + Rural Economy practice",
            "Free district Study Circle hostel & printed booklets",
        ],
        "official_url": "https://tspsc.gov.in",
    },
    {
        "code": "rural_digital_csc",
        "title": "Spoken English, Tally & Village MeeSeva / CSC Operator",
        "title_te": "స్పోకెన్ ఇంగ్లీష్ & గ్రామ మీసేవ / CSC ఆపరేటర్",
        "category": "digital_skills",
        "duration_label": "8 Weeks (Mobile + Center)",
        "fee_or_stipend": "Free PMGDISHA / Skill India Certification",
        "provider": "CSC Academy & NSDC",
        "next_intake_label": "Open Now",
        "target_grades": ["class_10", "inter_12", "iti_diploma", "ug_degree", "skill_seeker"],
        "highlights": [
            "Launch a village digital services desk for Aadhaar, Banking & Schemes",
            "Practical spoken English & Excel billing skills for agribusiness jobs",
        ],
        "official_url": "https://cscacademy.org",
    },
]


# Daily Bilingual Practice Quiz (Rural Aptitude, Agriculture Science & General Awareness)
DAILY_QUIZ_BANK: List[Dict[str, Any]] = [
    {
        "id": "q_agri_1",
        "subject": "Agri-Science • వ్యవసాయ విజ్ఞానం",
        "question_en": "Which soil nutrient primarily boosts root growth and flowering in Soybean & pulses?",
        "question_te": "సోయాబీన్ మరియు పప్పుధాన్యాలలో వేర్ల పెరుగుదల, పూతకు ప్రధానంగా ఉపయోగపడే పోషకం ఏది?",
        "options_en": [
            "Phosphorus (DAP / SSP)",
            "Sodium Chloride",
            "Pure Calcium Carbonate",
            "Carbon Monoxide",
        ],
        "options_te": [
            "భాస్వరం (ఫాస్ఫరస్ - DAP / SSP)",
            "సోడియం క్లోరైడ్",
            "కాల్షియం కార్బొనేట్",
            "కార్బన్ మోనాక్సైడ్",
        ],
        "correct_index": 0,
        "explanation_en": "Phosphorus (P) strengthens root nodules and nitrogen fixation in Soybean and pulse crops.",
        "explanation_te": "భాస్వరం (ఫాస్ఫరస్) సోయాబీన్ వేర్ల బుడిపెలను బలోపేతం చేసి మంచి పూత, కాయలు రావడానికి సహాయపడుతుంది.",
    },
    {
        "id": "q_scheme_2",
        "subject": "Scholarships • ప్రభుత్వ పథకాలు",
        "question_en": "What is the official national portal for central student scholarships like NMMS & PM-YASASVI?",
        "question_te": "NMMS మరియు PM-YASASVI వంటి కేంద్ర విద్యార్థి స్కాలర్‌షిప్‌ల అధికారిక పోర్టల్ ఏది?",
        "options_en": [
            "National Scholarship Portal (scholarships.gov.in)",
            "IRCTC Portal",
            "Fastag Portal",
            "Vahan Portal",
        ],
        "options_te": [
            "నేషనల్ స్కాలర్‌షిప్ పోర్టల్ (scholarships.gov.in)",
            "IRCTC పోర్టల్",
            "ఫాస్టాగ్ పోర్టల్",
            "వాహన్ పోర్టల్",
        ],
        "correct_index": 0,
        "explanation_en": "All central scholarships use One-Time Registration (OTR) on scholarships.gov.in with Aadhaar DBT.",
        "explanation_te": "అన్ని కేంద్ర స్కాలర్‌షిప్‌లకు scholarships.gov.in లో ఆధార్ OTR ద్వారా దరఖాస్తు చేసుకోవాలి.",
    },
    {
        "id": "q_math_3",
        "subject": "Rural Aptitude • గణితం & తర్కం",
        "question_en": "A farmer sells 6 quintals of Soybean at ₹4,850 per quintal. What is the total revenue?",
        "question_te": "ఒక రైతు క్వింటాల్ ₹4,850 చొప్పున 6 క్వింటాళ్ల సోయాబీన్ అమ్మితే మొత్తం ఆదాయం ఎంత?",
        "options_en": [
            "₹27,900",
            "₹29,100",
            "₹28,500",
            "₹30,100",
        ],
        "options_te": [
            "₹27,900",
            "₹29,100",
            "₹28,500",
            "₹30,100",
        ],
        "correct_index": 1,
        "explanation_en": "6 × ₹4,850 = (6 × 4,800) + (6 × 50) = 28,800 + 300 = ₹29,100.",
        "explanation_te": "6 × ₹4,850 = ₹28,800 + ₹300 = ₹29,100. మార్కెట్‌లో లెక్కలు త్వరగా వేయడానికి ఈ పద్ధతి ఉపయోగపడుతుంది!",
    },
]


DEFAULT_MILESTONES: List[Dict[str, Any]] = [
    {
        "id": "ms_otr_aadhaar",
        "track_code": "scholarships",
        "title": "Complete NSP OTR & link Aadhaar with Bank Passbook",
        "title_te": "NSP OTR పూర్తి చేసి బ్యాంక్ ఖాతాకు ఆధార్ లింక్ చేయండి",
        "category": "scholarship_prep",
        "estimated_minutes": 15,
        "xp_reward": 30,
        "completed": True,
    },
    {
        "id": "ms_income_cert",
        "track_code": "scholarships",
        "title": "Verify latest Income & Bonafide Certificates at MeeSeva",
        "title_te": "మీసేవలో తాజా ఆదాయ & బోనఫైడ్ సర్టిఫికెట్లు సిద్ధం చేయండి",
        "category": "scholarship_prep",
        "estimated_minutes": 20,
        "xp_reward": 30,
        "completed": False,
    },
    {
        "id": "ms_polycet_syllabus",
        "track_code": "pjtsau_agri_polytechnic",
        "title": "Review TS POLYCET / Agri-Polytechnic 40% Farmer Quota guide",
        "title_te": "వ్యవసాయ పాలిటెక్నిక్ 40% రైతు కోటా నిబంధనలు చదవండి",
        "category": "career_track",
        "estimated_minutes": 15,
        "xp_reward": 25,
        "completed": False,
    },
    {
        "id": "ms_daily_quiz",
        "track_code": "daily_practice",
        "title": "Complete today's 3-question bilingual practice quiz",
        "title_te": "ఈరోజు 3 ప్రశ్నల ద్విభాషా ప్రాక్టీస్ క్విజ్ పూర్తి చేయండి",
        "category": "daily_practice",
        "estimated_minutes": 5,
        "xp_reward": 40,
        "completed": False,
    },
]


def _generate_scholarship_voice_script(
    scholarship: Dict[str, Any],
    resident_name: str,
    days_before: int,
    language: str,
) -> Tuple[str, str, str, str]:
    lang = (language or "te").strip().lower()
    title = scholarship["title"]
    title_te = scholarship["title_te"]
    deadline = scholarship["deadline_label"]
    benefit = scholarship["benefit_label"]

    en_script = (
        f"Namaskaram {resident_name}! This is Lakshmi from VillageNova. "
        f"Reminder: {title} ({benefit}) closes on {deadline}. "
        f"Keep your Aadhaar, Income Certificate, and Bonafide ready {days_before} days early."
    )

    if lang.startswith("te"):
        voice_script = (
            f"నమస్కారం {resident_name} గారు! నేను మీ గ్రామ నోవా లక్ష్మిని. "
            f"{title_te} ({benefit}) దరఖాస్తు గడువు {deadline} న ముగుస్తుంది. "
            f"గడువుకు {days_before} రోజుల ముందే ఆధార్, ఆదాయ పత్రం, బోనఫైడ్ సిద్ధం చేసుకోండి!"
        )
        notif_title = f"🎓 స్కాలర్‌షిప్ రిమైండర్: {title_te}"
        notif_body = f"గడువు: {deadline} • {benefit} • మీసేవ/NSP లో త్వరగా దరఖాస్తు చేయండి."
    elif lang.startswith("hi"):
        voice_script = (
            f"नमस्कार {resident_name} जी! मैं विलेज नोवा से लक्ष्मी बोल रही हूँ। "
            f"{title} ({benefit}) की अंतिम तिथि {deadline} है। "
            f"कृपया {days_before} दिन पहले आधार, आय प्रमाण पत्र और बोनाफाइड तैयार रखें!"
        )
        notif_title = f"🎓 छात्रवृत्ति अलर्ट: {title}"
        notif_body = f"अंतिम तिथि: {deadline} • {benefit} • समय से पहले आवेदन करें।"
    else:
        voice_script = en_script
        notif_title = f"🎓 Scholarship Reminder: {title}"
        notif_body = f"Deadline: {deadline} • {benefit} • Keep documents ready {days_before}d early."

    return voice_script, en_script, notif_title, notif_body


def evaluate_scholarship_match(
    scholarship: Dict[str, Any],
    grade_level: str,
    family_income_inr: int,
    is_girl_student: bool,
) -> Tuple[bool, int, List[str]]:
    """Deterministic eligibility validator for rural scholarships (zero LLM hallucination)."""
    reasons: List[str] = []
    score = 50
    eligible = True

    if grade_level in scholarship["eligible_grades"]:
        score += 25
        reasons.append(f"Matches your stage ({GRADE_LABELS.get(grade_level, grade_level)})")
    else:
        score -= 20
        eligible = False
        reasons.append("Open to other academic stages")

    if family_income_inr <= scholarship["max_income_inr"]:
        score += 20
        reasons.append(f"Income within limit (<= ₹{scholarship['max_income_inr']:,}/yr)")
    else:
        score -= 30
        eligible = False
        reasons.append(f"Income exceeds ₹{scholarship['max_income_inr']:,}/yr threshold")

    if scholarship.get("girls_only"):
        if is_girl_student:
            score += 10
            reasons.append("Priority Girls' Technical Empowerment Scholarship")
        else:
            eligible = False
            score = max(25, score - 25)
            reasons.append("Dedicated for Girl Students in Household")

    return eligible, max(0, min(100, score)), reasons


class EducationServiceStore:
    """
    Stateful Week 19 Education, Scholarships & Rural Youth Career Hub service.
    Scoped per resident user_id with deterministic seeding for instant demo & offline resilience.
    """

    def __init__(self) -> None:
        self._profiles: Dict[str, Dict[str, Any]] = {}
        self._bookmarks: Dict[str, set] = {}
        self._reminded: Dict[str, set] = {}
        self._milestones: Dict[str, List[Dict[str, Any]]] = {}
        self._latest_quiz_pct: Dict[str, Optional[int]] = {}

    def _ensure_user_seeded(self, user_id: str, resident_name: str = "Ravi") -> None:
        if user_id not in self._profiles:
            self._profiles[user_id] = {
                "resident_id": user_id,
                "learner_name": f"{resident_name} (Youth / Student)",
                "grade_level": "inter_12",
                "target_goal": "PJTSAU Agri-Polytechnic & Government Scholarships",
                "family_income_inr": 150000,
                "is_girl_student": False,
                "preferred_language": "te",
                "study_streak_days": 3,
                "total_xp": 120,
            }
            self._bookmarks[user_id] = {"ts_epass_postmatric", "icar_agri_diploma"}
            self._reminded[user_id] = set()
            self._milestones[user_id] = [dict(m) for m in DEFAULT_MILESTONES]
            self._latest_quiz_pct[user_id] = None

    def _build_profile_out(self, user_id: str) -> EducationProfileOut:
        p = self._profiles[user_id]
        return EducationProfileOut(
            resident_id=user_id,
            learner_name=p["learner_name"],
            grade_level=p["grade_level"],
            grade_label=GRADE_LABELS.get(p["grade_level"], p["grade_level"]),
            target_goal=p["target_goal"],
            family_income_inr=int(p["family_income_inr"]),
            is_girl_student=bool(p["is_girl_student"]),
            preferred_language=p["preferred_language"],
            study_streak_days=int(p["study_streak_days"]),
            total_xp=int(p["total_xp"]),
        )

    def get_dashboard(self, user_id: str, resident_name: str = "Ravi") -> EducationDashboardOut:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        profile = self._build_profile_out(user_id)
        bookmarks = self._bookmarks[user_id]
        reminded = self._reminded[user_id]

        scholarships: List[ScholarshipItemOut] = []
        for s in SCHOLARSHIP_CATALOG:
            is_el, score, reasons = evaluate_scholarship_match(
                s,
                grade_level=profile.grade_level,
                family_income_inr=profile.family_income_inr,
                is_girl_student=profile.is_girl_student,
            )
            scholarships.append(
                ScholarshipItemOut(
                    code=s["code"],
                    title=s["title"],
                    title_te=s["title_te"],
                    provider=s["provider"],
                    category=s["category"],
                    benefit_label=s["benefit_label"],
                    benefit_inr=int(s["benefit_inr"]),
                    deadline_label=s["deadline_label"],
                    days_left=int(s["days_left"]),
                    eligible_grades=list(s["eligible_grades"]),
                    max_income_inr=int(s["max_income_inr"]),
                    girls_only=bool(s["girls_only"]),
                    eligibility_match_score=score,
                    is_eligible=is_el,
                    match_reasons=reasons,
                    required_documents=list(s["required_documents"]),
                    official_url=s["official_url"],
                    is_bookmarked=s["code"] in bookmarks,
                    reminder_scheduled=s["code"] in reminded,
                )
            )
        scholarships.sort(key=lambda x: (-int(x.is_eligible), -x.eligibility_match_score, x.days_left))

        eligible_cnt = sum(1 for x in scholarships if x.is_eligible)

        # Rank career tracks relevant to the learner's grade first
        tracks: List[CareerTrackItemOut] = [
            CareerTrackItemOut(**t)
            for t in sorted(
                CAREER_TRACKS,
                key=lambda item: (0 if profile.grade_level in item["target_grades"] else 1),
            )
        ]

        milestones = [LearningMilestoneOut(**m) for m in self._milestones[user_id]]
        done_cnt = sum(1 for m in milestones if m.completed)
        total_cnt = len(milestones)
        pct = int((done_cnt / total_cnt) * 100) if total_cnt else 0

        quiz_out = [
            QuizQuestionOut(
                id=q["id"],
                subject=q["subject"],
                question_en=q["question_en"],
                question_te=q["question_te"],
                options_en=list(q["options_en"]),
                options_te=list(q["options_te"]),
            )
            for q in DAILY_QUIZ_BANK
        ]

        return EducationDashboardOut(
            profile=profile,
            matched_scholarships=scholarships,
            eligible_scholarships_count=eligible_cnt,
            bookmarked_count=len(bookmarks),
            career_tracks=tracks,
            study_milestones=milestones,
            completed_milestones_count=done_cnt,
            total_milestones_count=total_cnt,
            milestone_progress_pct=pct,
            daily_quiz=quiz_out,
            latest_quiz_score_pct=self._latest_quiz_pct[user_id],
            mentor_tip_en=(
                f"You match {eligible_cnt} active scholarships! Complete your NSP OTR & keep your "
                "MeeSeva Income Certificate ready before the December closing window."
            ),
            mentor_tip_te=(
                f"మీకు {eligible_cnt} ప్రభుత్వ స్కాలర్‌షిప్‌లకు అర్హత ఉంది! డిసెంబర్ గడువు లోపు "
                "మీసేవ ఆదాయ పత్రం మరియు ఆధార్ లింక్ పూర్తి చేసుకోండి."
            ),
        )

    def update_profile(
        self,
        user_id: str,
        payload: EducationProfileUpdateRequest,
        resident_name: str = "Ravi",
    ) -> EducationProfileOut:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        p = self._profiles[user_id]
        if payload.grade_level is not None:
            g = payload.grade_level.strip().lower()
            if g not in GRADE_LABELS:
                raise ValueError(f"Unsupported grade_level '{payload.grade_level}'. Choose from: {', '.join(GRADE_LABELS.keys())}")
            p["grade_level"] = g
        if payload.learner_name is not None:
            p["learner_name"] = payload.learner_name.strip()
        if payload.target_goal is not None:
            p["target_goal"] = payload.target_goal.strip()
        if payload.family_income_inr is not None:
            p["family_income_inr"] = int(payload.family_income_inr)
        if payload.is_girl_student is not None:
            p["is_girl_student"] = bool(payload.is_girl_student)
        if payload.preferred_language is not None:
            p["preferred_language"] = payload.preferred_language.strip().lower()
        return self._build_profile_out(user_id)

    def toggle_bookmark(
        self,
        user_id: str,
        scholarship_code: str,
        resident_name: str = "Ravi",
    ) -> ScholarshipBookmarkOut:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        code = scholarship_code.strip().lower()
        item = next((s for s in SCHOLARSHIP_CATALOG if s["code"] == code), None)
        if not item:
            raise KeyError(f"Scholarship '{scholarship_code}' not found.")
        bookmarks = self._bookmarks[user_id]
        if code in bookmarks:
            bookmarks.remove(code)
            is_saved = False
        else:
            bookmarks.add(code)
            is_saved = True
        return ScholarshipBookmarkOut(
            scholarship_code=code,
            title=item["title"],
            is_bookmarked=is_saved,
            total_bookmarked=len(bookmarks),
        )

    def schedule_scholarship_reminder(
        self,
        user_id: str,
        scholarship_code: str,
        payload: ScholarshipReminderRequest,
        resident_name: str = "Ravi",
    ) -> ScholarshipReminderOut:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        code = scholarship_code.strip().lower()
        item = next((s for s in SCHOLARSHIP_CATALOG if s["code"] == code), None)
        if not item:
            raise KeyError(f"Scholarship '{scholarship_code}' not found.")

        voice_script, en_script, notif_title, notif_body = _generate_scholarship_voice_script(
            scholarship=item,
            resident_name=resident_name,
            days_before=payload.days_before_deadline,
            language=payload.language,
        )

        now = datetime.now(timezone.utc)
        reminder_id = str(uuid.uuid4())
        self._reminded[user_id].add(code)
        self._bookmarks[user_id].add(code)

        # Deliver directly into resident's unified Notification & Voice Alerts inbox!
        scheme_tracking_service._ensure_user_seeded(user_id, resident_name=resident_name)
        scheme_tracking_service._notifications[user_id].insert(
            0,
            NotificationItemOut(
                id=reminder_id,
                domain="education",
                title=notif_title,
                body=notif_body,
                voice_script=voice_script,
                language=payload.language,
                priority="high" if int(item["days_left"]) <= 30 else "medium",
                related_code=code,
                scheduled_for=now,
                is_read=False,
                created_at=now,
            ),
        )

        return ScholarshipReminderOut(
            reminder_id=reminder_id,
            scholarship_code=code,
            scholarship_title=item["title"],
            language=payload.language,
            channel=payload.channel,
            voice_script=voice_script,
            voice_script_english=en_script,
            notification_title=notif_title,
            notification_body=notif_body,
            created_at=now,
        )

    def toggle_milestone(
        self,
        user_id: str,
        milestone_id: str,
        resident_name: str = "Ravi",
    ) -> MilestoneToggleOut:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        milestones = self._milestones[user_id]
        target = next((m for m in milestones if m["id"] == milestone_id), None)
        if not target:
            raise KeyError(f"Learning milestone '{milestone_id}' not found.")

        was_done = bool(target["completed"])
        target["completed"] = not was_done
        xp = int(target["xp_reward"])
        if target["completed"]:
            self._profiles[user_id]["total_xp"] += xp
        else:
            self._profiles[user_id]["total_xp"] = max(0, self._profiles[user_id]["total_xp"] - xp)

        done_cnt = sum(1 for m in milestones if m["completed"])
        total_cnt = len(milestones)
        pct = int((done_cnt / total_cnt) * 100) if total_cnt else 0
        return MilestoneToggleOut(
            milestone=LearningMilestoneOut(**target),
            completed_count=done_cnt,
            total_count=total_cnt,
            total_xp=int(self._profiles[user_id]["total_xp"]),
            progress_percentage=pct,
        )

    def submit_daily_quiz(
        self,
        user_id: str,
        payload: QuizSubmitRequest,
        resident_name: str = "Ravi",
    ) -> QuizSubmitResponse:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        feedback: List[QuizQuestionFeedbackOut] = []
        score = 0

        for q in DAILY_QUIZ_BANK:
            qid = q["id"]
            chosen = int(payload.answers.get(qid, -1))
            correct = int(q["correct_index"])
            is_ok = chosen == correct
            if is_ok:
                score += 1
            feedback.append(
                QuizQuestionFeedbackOut(
                    question_id=qid,
                    chosen_index=chosen,
                    correct_index=correct,
                    is_correct=is_ok,
                    explanation_en=q["explanation_en"],
                    explanation_te=q["explanation_te"],
                )
            )

        total = len(DAILY_QUIZ_BANK)
        pct = int((score / total) * 100) if total else 0
        xp_earned = 15 + (score * 15)

        p = self._profiles[user_id]
        p["total_xp"] += xp_earned
        if self._latest_quiz_pct[user_id] is None:
            p["study_streak_days"] += 1
        self._latest_quiz_pct[user_id] = pct

        # Auto-mark daily quiz milestone completed!
        for m in self._milestones[user_id]:
            if m["id"] == "ms_daily_quiz" and not m["completed"]:
                m["completed"] = True

        if score == total:
            enc_en = "Brilliant! Full 3/3 score — Lakshmi & Raju are proud of you!"
            enc_te = "అద్భుతం! 3/3 పూర్తి మార్కులు — లక్ష్మి & రాజు మీ గురించి గర్వపడుతున్నారు!"
        elif score >= 2:
            enc_en = "Great job! Keep practicing 5 minutes daily to ace scholarships & exams."
            enc_te = "చాలా బాగుంది! రోజూ 5 నిమిషాలు ప్రాక్టీస్ చేస్తే పరీక్షల్లో సులభంగా విజయం సాధిస్తారు."
        else:
            enc_en = "Nice try! Read Lakshmi's explanations below and try again tomorrow."
            enc_te = "మంచి ప్రయత్నం! కింద ఉన్న వివరణలు చదివి రేపు మళ్లీ ప్రయత్నించండి."

        return QuizSubmitResponse(
            score=score,
            total_questions=total,
            percentage=pct,
            xp_earned=xp_earned,
            total_xp=int(p["total_xp"]),
            study_streak_days=int(p["study_streak_days"]),
            encouragement_en=enc_en,
            encouragement_te=enc_te,
            feedback=feedback,
        )

    def get_home_counts(self, user_id: str) -> Tuple[int, int, int, int]:
        """Returns (eligible_scholarships_count, study_streak_days, completed_milestones, total_milestones)."""
        dash = self.get_dashboard(user_id)
        return (
            dash.eligible_scholarships_count,
            dash.profile.study_streak_days,
            dash.completed_milestones_count,
            dash.total_milestones_count,
        )

    def get_ai_education_summary(self, user_id: str) -> Dict[str, Any]:
        """Structured education snapshot injected into Ask VillageNova AI Orchestrator."""
        dash = self.get_dashboard(user_id)
        top_scholarships = [s for s in dash.matched_scholarships if s.is_eligible][:3]
        return {
            "grade_level": dash.profile.grade_level,
            "grade_label": dash.profile.grade_label,
            "target_goal": dash.profile.target_goal,
            "family_income_inr": dash.profile.family_income_inr,
            "is_girl_student": dash.profile.is_girl_student,
            "study_streak_days": dash.profile.study_streak_days,
            "total_xp": dash.profile.total_xp,
            "eligible_scholarships_count": dash.eligible_scholarships_count,
            "top_scholarships": [
                {
                    "code": s.code,
                    "title": s.title,
                    "benefit": s.benefit_label,
                    "deadline": s.deadline_label,
                }
                for s in top_scholarships
            ],
            "completed_milestones": dash.completed_milestones_count,
            "total_milestones": dash.total_milestones_count,
        }


# Singleton Week 19 Education Hub store
education_service = EducationServiceStore()
