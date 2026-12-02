"""
VillageNova Week 18 Service: My Livestock Space, Dairy Milk Yield Ledger,
Deterministic ICAR / NADCP Vaccination Scheduler & Multilingual Voice Reminder Sync.
"""

from datetime import date, datetime, timedelta, timezone
from typing import Any, Dict, List, Optional, Tuple
import uuid

from app.schemas.livestock import (
    LivestockAnimalOut,
    LivestockCreateRequest,
    LivestockHealthRecordRequest,
    LivestockRecordOut,
    LivestockReminderOut,
    LivestockReminderRequest,
    LivestockSpaceDashboardOut,
    MilkYieldEntryOut,
    MilkYieldLogRequest,
    VaccinationScheduleItemOut,
)
from app.schemas.notification import NotificationItemOut


VALID_SPECIES = {"buffalo", "cow", "goat", "sheep", "ox"}
VALID_LACTATION_STAGES = {"milking", "dry", "pregnant", "calf", "working"}
VALID_SESSIONS = {"morning", "evening", "daily_total"}

DEFAULT_BREEDS: Dict[str, str] = {
    "buffalo": "Murrah",
    "cow": "Gir Cross",
    "goat": "Osmanabadi",
    "sheep": "Deccani",
    "ox": "Ongole",
}

VACCINE_CADENCE_DAYS: Dict[str, int] = {
    "fmd": 180,
    "hs": 365,
    "bq": 365,
    "brucellosis": 3650,  # One-time calf immunization (4-8 months)
    "ppr": 1095,  # Every 3 years for goats/sheep
    "et": 365,
    "deworming": 90,
}


def _today_utc() -> date:
    return datetime.now(timezone.utc).date()


def _status_for_days(days_until_due: int) -> str:
    if days_until_due < 0:
        return "overdue"
    if days_until_due <= 15:
        return "due_soon"
    return "upcoming"


def estimate_dairy_payout_inr(
    species: str,
    milk_liters: float,
    fat_percentage: Optional[float] = None,
) -> float:
    """
    Estimates Telangana Vijaya Dairy / local village dairy cooperative payout in INR,
    including the ₹4/L Telangana dairy cooperative incentive bonus.
    """
    sp = (species or "buffalo").strip().lower()
    if sp == "buffalo":
        fat = fat_percentage if fat_percentage is not None else 7.0
        rate = 52.0 + max(0.0, fat - 6.0) * 5.0 + 4.0
    elif sp == "cow":
        fat = fat_percentage if fat_percentage is not None else 4.0
        rate = 36.0 + max(0.0, fat - 3.5) * 4.0 + 4.0
    elif sp in {"goat", "sheep"}:
        rate = 60.0
    else:
        rate = 44.0
    return round(milk_liters * rate, 2)


def generate_vaccination_schedule(
    livestock_id: str,
    animal_name: str,
    species: str,
    age_months: int,
    lactation_stage: str,
    reference_date: Optional[date] = None,
    custom_offsets: Optional[Dict[str, int]] = None,
) -> List[Dict[str, Any]]:
    """
    Deterministic ICAR-IVRI & DAHD National Animal Disease Control Programme (NADCP)
    vaccination and deworming schedule generator.
    """
    today = reference_date or _today_utc()
    sp = (species or "buffalo").strip().lower()
    stage = (lactation_stage or "milking").strip().lower()
    offsets = custom_offsets or {}

    is_pregnant = stage == "pregnant"
    deworm_note = (
        "Use pregnancy-safe Fenbendazole bolus (5 mg/kg) under vet guidance; avoid Albendazole in 1st trimester."
        if is_pregnant
        else "Administer Fenbendazole or Albendazole early morning before green fodder; repeat every 90 days."
    )

    items: List[Dict[str, Any]] = []

    if sp in {"buffalo", "cow", "ox"}:
        fmd_due = today + timedelta(days=offsets.get("fmd", 12))
        deworm_due = today + timedelta(days=offsets.get("deworming", 20))
        hs_due = today + timedelta(days=offsets.get("hs", 75))
        bq_due = today + timedelta(days=offsets.get("bq", 90))

        items.extend(
            [
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-fmd")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "fmd",
                    "vaccine_name": "FMD (Foot & Mouth Disease — NADCP)",
                    "disease_protected": "Foot & Mouth Disease (Galikuntu)",
                    "recommended_window": "Bi-annual (Mar–Apr & Sep–Oct)",
                    "due_date": fmd_due,
                    "is_free_nadcp": True,
                    "administration_notes": "Free doorstep vaccination by Mandal Veterinary Assistant under NADCP. Ensure Bharat Pashudhan ear-tag entry.",
                    "last_completed_date": None,
                },
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-deworming")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "deworming",
                    "vaccine_name": "Quarterly Broad-Spectrum Deworming",
                    "disease_protected": "Gastrointestinal Worms & Liver Fluke",
                    "recommended_window": "Every 90 Days (Pre/Post Monsoon)",
                    "due_date": deworm_due,
                    "is_free_nadcp": False,
                    "administration_notes": deworm_note,
                    "last_completed_date": None,
                },
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-hs")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "hs",
                    "vaccine_name": "HS (Haemorrhagic Septicaemia)",
                    "disease_protected": "Galagotu / Throat Swelling Fever",
                    "recommended_window": "Annual Pre-Monsoon (May–Jun)",
                    "due_date": hs_due,
                    "is_free_nadcp": True,
                    "administration_notes": "Must complete 2–3 weeks before onset of heavy monsoon rains.",
                    "last_completed_date": None,
                },
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-bq")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "bq",
                    "vaccine_name": "BQ (Black Quarter)",
                    "disease_protected": "Blackleg / Jabba Vyadhi",
                    "recommended_window": "Annual Pre-Monsoon (May–Jun)",
                    "due_date": bq_due,
                    "is_free_nadcp": True,
                    "administration_notes": "Critical for young cattle and buffaloes aged 6 months to 3 years.",
                    "last_completed_date": None,
                },
            ]
        )

        if age_months <= 10 or stage == "calf":
            bruc_due = today + timedelta(days=offsets.get("brucellosis", 10))
            items.append(
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-brucellosis")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "brucellosis",
                    "vaccine_name": "Brucellosis (S19 One-Time Calf Shot)",
                    "disease_protected": "Contagious Abortion (Brucellosis)",
                    "recommended_window": "Once between 4–8 months (Female Calves)",
                    "due_date": bruc_due,
                    "is_free_nadcp": True,
                    "administration_notes": "Free under NADCP for female calves (4–8 months); protects lifelong fertility.",
                    "last_completed_date": None,
                }
            )
    else:
        # Goat / Sheep schedule
        ppr_due = today + timedelta(days=offsets.get("ppr", 14))
        et_due = today + timedelta(days=offsets.get("et", 45))
        deworm_due = today + timedelta(days=offsets.get("deworming", 18))

        items.extend(
            [
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-ppr")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "ppr",
                    "vaccine_name": "PPR (Goat & Sheep Plague — NADCP)",
                    "disease_protected": "Peste des Petits Ruminants",
                    "recommended_window": "Every 3 Years (From 4 months age)",
                    "due_date": ppr_due,
                    "is_free_nadcp": True,
                    "administration_notes": "Free NADCP immunization through village veterinary sub-centre.",
                    "last_completed_date": None,
                },
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-deworming")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "deworming",
                    "vaccine_name": "Quarterly Small-Ruminant Deworming",
                    "disease_protected": "Haemonchus & Internal Parasites",
                    "recommended_window": "Every 90 Days",
                    "due_date": deworm_due,
                    "is_free_nadcp": False,
                    "administration_notes": deworm_note,
                    "last_completed_date": None,
                },
                {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"vac-{livestock_id}-et")),
                    "livestock_id": livestock_id,
                    "animal_name": animal_name,
                    "species": sp,
                    "vaccine_code": "et",
                    "vaccine_name": "ET (Enterotoxaemia)",
                    "disease_protected": "Pulpy Kidney Disease",
                    "recommended_window": "Annual Pre-Monsoon",
                    "due_date": et_due,
                    "is_free_nadcp": True,
                    "administration_notes": "Give booster 2 weeks later for kids/lambs vaccinated for the first time.",
                    "last_completed_date": None,
                },
            ]
        )

    return items


def generate_vaccination_voice_script(
    animal_name: str,
    species: str,
    vaccine_name: str,
    due_date: date,
    days_until_due: int,
    resident_name: str = "Ravi",
    language: str = "te",
    is_free_nadcp: bool = True,
) -> Tuple[str, str, str, str]:
    """
    Generates concise spoken audio reminder scripts in Telugu, Hindi, and English
    plus notification title & body for livestock vaccination/deworming alerts.
    """
    due_str = due_date.strftime("%d %b %Y")
    urgency_en = (
        f"due in {days_until_due} days ({due_str})"
        if days_until_due > 0
        else ("due today" if days_until_due == 0 else f"overdue by {abs(days_until_due)} days")
    )
    free_en = "Free doorstep NADCP vaccination available via 1962 vet helpline." if is_free_nadcp else "Consult Mandal Vet or dial 1962."

    en_script = (
        f"Namaste {resident_name}! Livestock care reminder for {animal_name} ({species}): "
        f"{vaccine_name} is {urgency_en}. {free_en}"
    )

    lang = (language or "te").strip().lower()
    if lang == "te":
        te_urgency = (
            f"ఇంకా {days_until_due} రోజుల్లో ({due_str}) వేయాలి"
            if days_until_due > 0
            else (f"ఈరోజు ({due_str}) వేయాలి" if days_until_due == 0 else f"{abs(days_until_due)} రోజులు ఆలస్యమైంది")
        )
        free_te = "NADCP ఉచిత టీకా కోసం 1962 పశు సంజీవని లేదా మండల పశువైద్యుడిని సంప్రదించండి." if is_free_nadcp else "మండల పశువైద్యుడిని లేదా 1962 ను సంప్రదించండి."
        localized = (
            f"నమస్కారం {resident_name} గారు! మీ {animal_name} ({species}) కోసం ముఖ్య రిమైండర్: "
            f"{vaccine_name} {te_urgency}. {free_te}"
        )
    elif lang == "hi":
        hi_urgency = (
            f"{days_until_due} दिनों में ({due_str}) लगवाना है"
            if days_until_due > 0
            else (f"आज ({due_str}) लगवाना है" if days_until_due == 0 else f"{abs(days_until_due)} दिन देरी हो चुकी है")
        )
        free_hi = "NADCP के तहत मुफ्त टीकाकरण हेतु 1962 पशु संजीवनी पर कॉल करें।" if is_free_nadcp else "नजदीकी पशु चिकित्सक या 1962 से संपर्क करें।"
        localized = (
            f"नमस्ते {resident_name} जी! आपके पशु {animal_name} ({species}) का रिमाइंडर: "
            f"{vaccine_name} {hi_urgency}। {free_hi}"
        )
    else:
        localized = en_script

    notif_title = f"💉 Vet Alert ({animal_name}): {vaccine_name.split('(')[0].strip()}"
    notif_body = f"Due {due_str} ({urgency_en}) • {free_en}"
    return localized, en_script, notif_title, notif_body


class LivestockServiceStore:
    """
    In-memory stateful livestock & dairy store mirroring Week 18 PostgreSQL tables
    (`livestock_profiles` & `livestock_records`) for instant offline/demo execution.
    """

    def __init__(self) -> None:
        self._animals: Dict[str, List[Dict[str, Any]]] = {}
        self._schedules: Dict[str, List[Dict[str, Any]]] = {}
        self._milk_logs: Dict[str, List[Dict[str, Any]]] = {}
        self._health_records: Dict[str, List[Dict[str, Any]]] = {}

    def _ensure_user_seeded(self, user_id: str) -> None:
        if user_id in self._animals:
            return

        now = datetime.now(timezone.utc)
        today = now.date()

        lakshmi_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"animal-{user_id}-lakshmi"))
        gauri_id = str(uuid.uuid5(uuid.NAMESPACE_DNS, f"animal-{user_id}-gauri"))

        self._animals[user_id] = [
            {
                "id": lakshmi_id,
                "animal_name": "Lakshmi",
                "tag_number": "IN-36-VKB-104829",
                "species": "buffalo",
                "breed": "Murrah",
                "age_months": 48,
                "weight_kg": 510.0,
                "lactation_stage": "milking",
                "daily_milk_target_liters": 9.0,
                "health_status": "healthy",
                "notes": "Peak 2nd lactation; fed Napier green grass + soybean straw + 3.5 kg dairy concentrate.",
                "created_at": now - timedelta(days=90),
            },
            {
                "id": gauri_id,
                "animal_name": "Gauri",
                "tag_number": "IN-36-VKB-104834",
                "species": "cow",
                "breed": "Gir Cross",
                "age_months": 30,
                "weight_kg": 385.0,
                "lactation_stage": "pregnant",
                "daily_milk_target_liters": 0.0,
                "health_status": "healthy",
                "notes": "7 months pregnant; dry transition ration with 50g chelated mineral mix daily.",
                "created_at": now - timedelta(days=45),
            },
        ]

        sched_lakshmi = generate_vaccination_schedule(
            livestock_id=lakshmi_id,
            animal_name="Lakshmi",
            species="buffalo",
            age_months=48,
            lactation_stage="milking",
            reference_date=today,
            custom_offsets={"fmd": 5, "deworming": 14, "hs": 68, "bq": 82},
        )
        sched_gauri = generate_vaccination_schedule(
            livestock_id=gauri_id,
            animal_name="Gauri",
            species="cow",
            age_months=30,
            lactation_stage="pregnant",
            reference_date=today,
            custom_offsets={"fmd": 28, "deworming": 10, "hs": 74, "bq": 90},
        )
        self._schedules[user_id] = sched_lakshmi + sched_gauri

        # Seed today's + yesterday's milk logs for Lakshmi (clamped to today UTC so midnight never shifts dates)
        today_floor = datetime(today.year, today.month, today.day, 0, 5, tzinfo=timezone.utc)
        morning_ts = max(today_floor, now - timedelta(hours=3))
        evening_ts = max(today_floor + timedelta(minutes=10), now - timedelta(hours=1))
        self._milk_logs[user_id] = [
            {
                "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"milk-{user_id}-1")),
                "livestock_id": lakshmi_id,
                "animal_name": "Lakshmi",
                "species": "buffalo",
                "milk_liters": 4.5,
                "fat_percentage": 7.3,
                "milking_session": "morning",
                "estimated_payout_inr": estimate_dairy_payout_inr("buffalo", 4.5, 7.3),
                "recorded_at": morning_ts,
                "notes": "Vijaya Dairy village booth collection #14",
            },
            {
                "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"milk-{user_id}-2")),
                "livestock_id": lakshmi_id,
                "animal_name": "Lakshmi",
                "species": "buffalo",
                "milk_liters": 4.1,
                "fat_percentage": 7.1,
                "milking_session": "evening",
                "estimated_payout_inr": estimate_dairy_payout_inr("buffalo", 4.1, 7.1),
                "recorded_at": evening_ts,
                "notes": "Steady evening yield after mineral lick",
            },
            {
                "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"milk-{user_id}-3")),
                "livestock_id": lakshmi_id,
                "animal_name": "Lakshmi",
                "species": "buffalo",
                "milk_liters": 8.4,
                "fat_percentage": 7.2,
                "milking_session": "daily_total",
                "estimated_payout_inr": estimate_dairy_payout_inr("buffalo", 8.4, 7.2),
                "recorded_at": now - timedelta(days=1, hours=2),
                "notes": "Yesterday's combined collection",
            },
        ]

        self._health_records[user_id] = [
            {
                "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"rec-{user_id}-1")),
                "livestock_id": lakshmi_id,
                "animal_name": "Lakshmi",
                "record_type": "deworming",
                "title": "Pre-Monsoon Fenbendazole Deworming",
                "vaccine_code": "deworming",
                "vaccine_name": "Fenbendazole 3g Bolus",
                "dose_notes": "Given orally on empty stomach; good appetite restored.",
                "cost_inr": 65.0,
                "recorded_at": now - timedelta(days=76),
                "next_due_date": today + timedelta(days=14),
                "status": "completed",
            }
        ]

    def _hydrate_schedule_items(self, user_id: str) -> List[VaccinationScheduleItemOut]:
        today = _today_utc()
        hydrated: List[VaccinationScheduleItemOut] = []
        for item in self._schedules[user_id]:
            days_left = (item["due_date"] - today).days
            hydrated.append(
                VaccinationScheduleItemOut(
                    id=item["id"],
                    livestock_id=item["livestock_id"],
                    animal_name=item["animal_name"],
                    species=item["species"],
                    vaccine_code=item["vaccine_code"],
                    vaccine_name=item["vaccine_name"],
                    disease_protected=item["disease_protected"],
                    recommended_window=item["recommended_window"],
                    due_date=item["due_date"],
                    days_until_due=days_left,
                    status=_status_for_days(days_left),
                    is_free_nadcp=item["is_free_nadcp"],
                    administration_notes=item["administration_notes"],
                    last_completed_date=item.get("last_completed_date"),
                )
            )
        hydrated.sort(key=lambda s: s.days_until_due)
        return hydrated

    def _hydrate_animal(
        self,
        animal: Dict[str, Any],
        milk_logs: List[Dict[str, Any]],
        schedule_items: List[VaccinationScheduleItemOut],
    ) -> LivestockAnimalOut:
        today = _today_utc()
        today_milk = round(
            sum(
                float(m["milk_liters"])
                for m in milk_logs
                if m["livestock_id"] == animal["id"] and m["recorded_at"].date() == today
            ),
            2,
        )
        animal_sched = [s for s in schedule_items if s.livestock_id == animal["id"]]
        next_vac = animal_sched[0] if animal_sched else None

        return LivestockAnimalOut(
            id=animal["id"],
            animal_name=animal["animal_name"],
            tag_number=animal.get("tag_number"),
            species=animal["species"],
            breed=animal.get("breed") or DEFAULT_BREEDS.get(animal["species"], "Indigenous"),
            age_months=int(animal["age_months"]),
            weight_kg=animal.get("weight_kg"),
            lactation_stage=animal["lactation_stage"],
            daily_milk_target_liters=float(animal.get("daily_milk_target_liters", 0.0)),
            today_milk_liters=today_milk,
            health_status=animal.get("health_status", "healthy"),
            next_vaccine_name=next_vac.vaccine_name if next_vac else None,
            next_vaccine_due_date=next_vac.due_date if next_vac else None,
            next_vaccine_status=next_vac.status if next_vac else None,
            notes=animal.get("notes"),
            created_at=animal["created_at"],
        )

    def get_dashboard(self, user_id: str) -> LivestockSpaceDashboardOut:
        self._ensure_user_seeded(user_id)
        today = _today_utc()
        week_cutoff = today - timedelta(days=6)

        schedule_items = self._hydrate_schedule_items(user_id)
        milk_logs = self._milk_logs[user_id]
        animals = [
            self._hydrate_animal(a, milk_logs, schedule_items)
            for a in self._animals[user_id]
        ]

        today_logs = [m for m in milk_logs if m["recorded_at"].date() == today]
        weekly_logs = [m for m in milk_logs if m["recorded_at"].date() >= week_cutoff]

        today_total_milk = round(sum(float(m["milk_liters"]) for m in today_logs), 2)
        weekly_total_milk = round(sum(float(m["milk_liters"]) for m in weekly_logs), 2)
        daily_income = round(sum(float(m["estimated_payout_inr"]) for m in today_logs), 2)
        milking_count = sum(1 for a in animals if a.lactation_stage == "milking")
        due_vac_count = sum(1 for s in schedule_items if s.status in {"due_soon", "overdue"})

        recent_milk = sorted(milk_logs, key=lambda m: m["recorded_at"], reverse=True)[:15]
        recent_records = sorted(
            self._health_records[user_id], key=lambda r: r["recorded_at"], reverse=True
        )[:15]

        return LivestockSpaceDashboardOut(
            herd_size=len(animals),
            milking_animals_count=milking_count,
            today_total_milk_liters=today_total_milk,
            weekly_milk_liters=weekly_total_milk,
            estimated_daily_dairy_income_inr=daily_income,
            due_vaccinations_count=due_vac_count,
            vet_helpline="1962",
            seasonal_feed_summary=(
                "Monsoon/Kharif Dairy Ration: 20–25 kg chaffed green fodder (Napier/Maize) + "
                "5–6 kg dry soybean/paddy straw + 400g concentrate per litre of milk + 50g mineral mix."
            ),
            animals=animals,
            vaccination_schedule=schedule_items,
            recent_milk_logs=[MilkYieldEntryOut(**m) for m in recent_milk],
            recent_health_records=[LivestockRecordOut(**r) for r in recent_records],
        )

    def register_animal(
        self,
        user_id: str,
        payload: LivestockCreateRequest,
        resident_name: str = "Ravi",
        explicit_id: Optional[str] = None,
    ) -> Tuple[LivestockAnimalOut, List[VaccinationScheduleItemOut]]:
        self._ensure_user_seeded(user_id)
        sp = payload.species.strip().lower()
        if sp not in VALID_SPECIES:
            raise ValueError(
                f"Invalid species '{payload.species}'. Allowed: {', '.join(sorted(VALID_SPECIES))}"
            )
        stage = payload.lactation_stage.strip().lower()
        if stage not in VALID_LACTATION_STAGES:
            raise ValueError(
                f"Invalid lactation_stage '{payload.lactation_stage}'. Allowed: {', '.join(sorted(VALID_LACTATION_STAGES))}"
            )

        now = datetime.now(timezone.utc)
        animal_id = explicit_id or str(uuid.uuid4())
        breed = (payload.breed or "").strip() or DEFAULT_BREEDS.get(sp, "Indigenous")
        tag_num = (
            payload.tag_number.strip()
            if payload.tag_number and payload.tag_number.strip()
            else f"IN-36-VKB-{str(uuid.uuid4().int)[:6]}"
        )
        default_target = payload.daily_milk_target_liters
        if stage != "milking" and default_target == 8.0:
            default_target = 0.0

        animal_dict: Dict[str, Any] = {
            "id": animal_id,
            "animal_name": payload.animal_name.strip(),
            "tag_number": tag_num,
            "species": sp,
            "breed": breed,
            "age_months": payload.age_months,
            "weight_kg": payload.weight_kg,
            "lactation_stage": stage,
            "daily_milk_target_liters": default_target,
            "health_status": payload.health_status.strip().lower() or "healthy",
            "notes": payload.notes.strip() if payload.notes else None,
            "created_at": now,
        }
        self._animals[user_id].insert(0, animal_dict)

        new_sched_dicts = generate_vaccination_schedule(
            livestock_id=animal_id,
            animal_name=animal_dict["animal_name"],
            species=sp,
            age_months=payload.age_months,
            lactation_stage=stage,
            reference_date=now.date(),
        )
        self._schedules[user_id].extend(new_sched_dicts)

        all_hydrated_sched = self._hydrate_schedule_items(user_id)
        animal_sched = [s for s in all_hydrated_sched if s.livestock_id == animal_id]
        hydrated_animal = self._hydrate_animal(animal_dict, self._milk_logs[user_id], all_hydrated_sched)

        # Auto-push the first due vaccination alert into the Week 17 Notification Inbox
        if animal_sched:
            from app.services.reminders import scheme_tracking_service

            first_vac = animal_sched[0]
            scheme_tracking_service._ensure_user_seeded(user_id, resident_name=resident_name)
            te_s, _en_s, n_title, n_body = generate_vaccination_voice_script(
                animal_name=animal_dict["animal_name"],
                species=sp,
                vaccine_name=first_vac.vaccine_name,
                due_date=first_vac.due_date,
                days_until_due=first_vac.days_until_due,
                resident_name=resident_name,
                language="te",
                is_free_nadcp=first_vac.is_free_nadcp,
            )
            scheme_tracking_service._notifications[user_id].insert(
                0,
                NotificationItemOut(
                    id=str(uuid.uuid4()),
                    domain="livestock",
                    title=n_title,
                    body=n_body,
                    voice_script=te_s,
                    language="te",
                    priority="high" if first_vac.days_until_due <= 15 else "normal",
                    related_code=first_vac.vaccine_code,
                    scheduled_for=now,
                    is_read=False,
                    created_at=now,
                ),
            )

        return hydrated_animal, animal_sched

    def get_animal_vaccinations(
        self, user_id: str, livestock_id: str
    ) -> Optional[List[VaccinationScheduleItemOut]]:
        self._ensure_user_seeded(user_id)
        if not any(a["id"] == livestock_id for a in self._animals[user_id]):
            return None
        return [s for s in self._hydrate_schedule_items(user_id) if s.livestock_id == livestock_id]

    def log_milk_yield(
        self,
        user_id: str,
        payload: MilkYieldLogRequest,
        livestock_id_override: Optional[str] = None,
    ) -> MilkYieldEntryOut:
        self._ensure_user_seeded(user_id)
        session = payload.milking_session.strip().lower()
        if session not in VALID_SESSIONS:
            raise ValueError(
                f"Invalid milking_session '{payload.milking_session}'. Allowed: {', '.join(sorted(VALID_SESSIONS))}"
            )

        target_id = livestock_id_override or payload.livestock_id
        animal = None
        if target_id:
            animal = next((a for a in self._animals[user_id] if a["id"] == target_id), None)
            if not animal:
                raise KeyError(f"Livestock animal '{target_id}' not found.")
        else:
            # Default to first milking animal or first animal in herd
            animal = next(
                (a for a in self._animals[user_id] if a["lactation_stage"] == "milking"),
                self._animals[user_id][0] if self._animals[user_id] else None,
            )
            if not animal:
                raise KeyError("No livestock registered yet. Please add an animal first.")

        now = datetime.now(timezone.utc)
        payout = estimate_dairy_payout_inr(animal["species"], payload.milk_liters, payload.fat_percentage)
        entry = {
            "id": str(uuid.uuid4()),
            "livestock_id": animal["id"],
            "animal_name": animal["animal_name"],
            "species": animal["species"],
            "milk_liters": round(float(payload.milk_liters), 2),
            "fat_percentage": round(float(payload.fat_percentage), 2) if payload.fat_percentage is not None else None,
            "milking_session": session,
            "estimated_payout_inr": payout,
            "recorded_at": now,
            "notes": payload.notes.strip() if payload.notes else None,
        }
        self._milk_logs[user_id].insert(0, entry)
        return MilkYieldEntryOut(**entry)

    def add_health_record(
        self,
        user_id: str,
        livestock_id: str,
        payload: LivestockHealthRecordRequest,
    ) -> LivestockRecordOut:
        self._ensure_user_seeded(user_id)
        animal = next((a for a in self._animals[user_id] if a["id"] == livestock_id), None)
        if not animal:
            raise KeyError(f"Livestock animal '{livestock_id}' not found.")

        now = datetime.now(timezone.utc)
        today = now.date()
        rec_type = payload.record_type.strip().lower()
        vac_code = payload.vaccine_code.strip().lower() if payload.vaccine_code else None
        next_due = payload.next_due_date

        # If this completes a scheduled vaccine or deworming, advance the next due date automatically
        if vac_code or rec_type == "deworming":
            target_code = vac_code or "deworming"
            cadence_days = VACCINE_CADENCE_DAYS.get(target_code, 180)
            computed_next_due = next_due or (today + timedelta(days=cadence_days))
            next_due = computed_next_due
            for sched in self._schedules[user_id]:
                if sched["livestock_id"] == livestock_id and sched["vaccine_code"] == target_code:
                    sched["last_completed_date"] = today
                    sched["due_date"] = computed_next_due
                    break

        rec = {
            "id": str(uuid.uuid4()),
            "livestock_id": livestock_id,
            "animal_name": animal["animal_name"],
            "record_type": rec_type,
            "title": payload.title.strip(),
            "vaccine_code": vac_code,
            "vaccine_name": payload.vaccine_name.strip() if payload.vaccine_name else None,
            "dose_notes": payload.dose_notes.strip() if payload.dose_notes else None,
            "cost_inr": round(float(payload.cost_inr), 2),
            "recorded_at": now,
            "next_due_date": next_due,
            "status": "completed",
        }
        self._health_records[user_id].insert(0, rec)
        return LivestockRecordOut(**rec)

    def schedule_vaccination_reminder(
        self,
        user_id: str,
        livestock_id: str,
        payload: LivestockReminderRequest,
        resident_name: str = "Ravi",
    ) -> LivestockReminderOut:
        from app.services.reminders import scheme_tracking_service

        self._ensure_user_seeded(user_id)
        animal = next((a for a in self._animals[user_id] if a["id"] == livestock_id), None)
        if not animal:
            raise KeyError(f"Livestock animal '{livestock_id}' not found.")

        animal_sched = [
            s for s in self._hydrate_schedule_items(user_id) if s.livestock_id == livestock_id
        ]
        if not animal_sched:
            raise KeyError(f"No vaccination schedule available for '{animal['animal_name']}'.")

        selected = animal_sched[0]
        if payload.vaccine_code:
            code_norm = payload.vaccine_code.strip().lower()
            matched = next((s for s in animal_sched if s.vaccine_code == code_norm), None)
            if matched:
                selected = matched

        voice_script, voice_en, notif_title, notif_body = generate_vaccination_voice_script(
            animal_name=animal["animal_name"],
            species=animal["species"],
            vaccine_name=selected.vaccine_name,
            due_date=selected.due_date,
            days_until_due=selected.days_until_due,
            resident_name=resident_name,
            language=payload.language,
            is_free_nadcp=selected.is_free_nadcp,
        )

        now = datetime.now(timezone.utc)
        notif_id = str(uuid.uuid4())
        scheme_tracking_service._ensure_user_seeded(user_id, resident_name=resident_name)
        scheme_tracking_service._notifications[user_id].insert(
            0,
            NotificationItemOut(
                id=notif_id,
                domain="livestock",
                title=notif_title,
                body=notif_body,
                voice_script=voice_script,
                language=payload.language,
                priority="critical" if selected.days_until_due <= 7 else "high",
                related_code=selected.vaccine_code,
                scheduled_for=now,
                is_read=False,
                created_at=now,
            ),
        )

        return LivestockReminderOut(
            notification_id=notif_id,
            livestock_id=livestock_id,
            animal_name=animal["animal_name"],
            vaccine_code=selected.vaccine_code,
            vaccine_name=selected.vaccine_name,
            due_date=selected.due_date,
            days_until_due=selected.days_until_due,
            language=payload.language,
            channel=payload.channel,
            voice_script=voice_script,
            voice_script_english=voice_en,
            notification_title=notif_title,
            notification_body=notif_body,
        )

    def get_home_counts(self, user_id: str) -> Tuple[int, float, int]:
        """Returns (livestock_count, today_milk_liters, due_vaccinations_count) for GET /v1/home."""
        dash = self.get_dashboard(user_id)
        return dash.herd_size, dash.today_total_milk_liters, dash.due_vaccinations_count

    def get_ai_herd_summary(self, user_id: str) -> Dict[str, Any]:
        """Structured herd context injected into Cattle Specialist AI prompts."""
        dash = self.get_dashboard(user_id)
        next_vac = dash.vaccination_schedule[0] if dash.vaccination_schedule else None
        return {
            "herd_size": dash.herd_size,
            "milking_animals": dash.milking_animals_count,
            "today_milk_liters": dash.today_total_milk_liters,
            "estimated_daily_income_inr": dash.estimated_daily_dairy_income_inr,
            "due_vaccinations_count": dash.due_vaccinations_count,
            "animals": [
                {
                    "id": a.id,
                    "name": a.animal_name,
                    "species": a.species,
                    "breed": a.breed,
                    "age_months": a.age_months,
                    "lactation_stage": a.lactation_stage,
                    "today_milk_liters": a.today_milk_liters,
                }
                for a in dash.animals[:6]
            ],
            "next_due_vaccine": (
                f"{next_vac.animal_name}: {next_vac.vaccine_name} (in {next_vac.days_until_due} days)"
                if next_vac
                else None
            ),
            "vet_helpline": dash.vet_helpline,
        }


# Singleton service store
livestock_service = LivestockServiceStore()
