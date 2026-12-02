"""
VillageNova Specialist AI Tools (Phase 3–4, Week 8–12)

Provides domain-specific tools for agriculture, weather, mandi market intelligence,
Leaf Crop Doctor pathology diagnosis, government schemes, and farm task management.
"""

from typing import Dict, Any, List, Optional, Tuple
import datetime
import logging

logger = logging.getLogger(__name__)


def get_hyperlocal_weather(
    village: str = "Ananthagiri",
    district: str = "Vikarabad",
    crop_name: str = "Soybean",
    crop_stage: str = "vegetative",
) -> Dict[str, Any]:
    """
    Retrieves current weather, 24-hour forecast, spray hazard triggers, and optimal spray window
    for a given village or mandal.
    """
    from app.services.weather import build_simulated_weather
    forecast = build_simulated_weather(
        village_name=village,
        scenario="default",
        crop_name=crop_name,
        crop_stage=crop_stage,
    )
    return {
        "location": f"{village}, {district}",
        "current_temp_c": forecast.temp_c,
        "current_humidity_pct": forecast.humidity_pct,
        "wind_speed_kmh": forecast.wind_speed_kmh,
        "forecast_rain_expected": forecast.rainfall_mm > 0,
        "rain_arrival_time": forecast.expected_rain_time or "No rain expected",
        "expected_precipitation_mm": forecast.rainfall_mm,
        "rain_probability_pct": forecast.rain_prob_pct,
        "spray_hazard": forecast.spray_risk_level,
        "spray_action": forecast.spray_action,
        "best_spray_window": forecast.best_spray_window,
        "irrigation_action": forecast.irrigation_action,
        "trigger_reasons": forecast.trigger_reasons,
        "advisory": forecast.advisory,
        "source": forecast.source,
        "timestamp": datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    }


def evaluate_spray_window(
    village: str = "Ananthagiri",
    crop_name: str = "Soybean",
    crop_stage: str = "vegetative",
    scenario: str = "default",
) -> Dict[str, Any]:
    """
    Evaluates IMD 3-4 hour rain-fastness, wind drift (>15 km/h), and flowering bee-pollinator
    triggers to determine whether spraying is safe now and identify the next safe window.
    """
    from app.services.weather import build_simulated_weather
    forecast = build_simulated_weather(
        village_name=village,
        scenario=scenario,
        crop_name=crop_name,
        crop_stage=crop_stage,
    )
    return {
        "village": forecast.village_name,
        "crop_name": crop_name,
        "crop_stage": crop_stage,
        "scenario": scenario,
        "spray_risk_level": forecast.spray_risk_level,
        "spray_action": forecast.spray_action,
        "is_spray_safe_now": forecast.spray_action == "SPRAY_ALLOWED",
        "best_spray_window": forecast.best_spray_window,
        "irrigation_action": forecast.irrigation_action,
        "trigger_reasons": forecast.trigger_reasons,
        "crop_stage_note": forecast.crop_stage_note,
    }


def get_crop_stage_guidance(
    crop_name: str = "Soybean",
    stage: str = "vegetative",
    days_since_sowing: int = 42
) -> Dict[str, Any]:
    """
    Returns agronomic recommendations and alert checklists for a crop's current stage.
    """
    normalized_crop = crop_name.strip().capitalize()

    if normalized_crop == "Soybean":
        return {
            "crop": "Soybean (JS-335)",
            "stage": stage,
            "days_since_sowing": days_since_sowing,
            "canopy_status": "Vegetative Branching & Canopy Closure (65% complete)",
            "key_vulnerabilities": [
                "Whitefly (vector for Yellow Mosaic Virus)",
                "Spodoptera leaf-eating caterpillar",
                "Root rot in waterlogged conditions"
            ],
            "water_requirement": "Moderate. Maintain field capacity; avoid stagnation.",
            "recommended_actions": [
                "Scout lower leaves for whitefly colonies and yellow mosaic speckling",
                "Install yellow sticky traps (6-8 per acre) across field borders",
                "Maintain open drainage channels ahead of forecasted evening rain"
            ],
            "nutrient_schedule": "Next split dose recommended at early flowering (Day 55-60)",
            "source": "PJTSAU Agricultural University Telangana & ICAR-IISR",
            "advisory_bulletin": "Kharif 2026 Issue #4"
        }
    elif normalized_crop == "Cotton":
        return {
            "crop": "Cotton (Bt)",
            "stage": stage,
            "days_since_sowing": days_since_sowing,
            "canopy_status": "Square formation & Monopodial branching",
            "key_vulnerabilities": ["Pink Bollworm", "Jassids", "Aphids"],
            "water_requirement": "High drainage sensitivity; cannot tolerate water stagnation.",
            "recommended_actions": [
                "Install pheromone traps for pink bollworm monitoring",
                "Foliar spray with 5% neem extract if sucking pests exceed ETL"
            ],
            "nutrient_schedule": "Top-dress with Urea and MOP at 45 DAS",
            "source": "Central Institute for Cotton Research (CICR)",
            "advisory_bulletin": "Kharif 2026 Advisory"
        }
    else:
        return {
            "crop": normalized_crop,
            "stage": stage,
            "days_since_sowing": days_since_sowing,
            "canopy_status": f"{stage.capitalize()} growth phase",
            "recommended_actions": [
                "Regular weed scouting and soil aeration",
                "Monitor for regional pest outbreaks with local Mandal Agriculture Officer"
            ],
            "source": "ICAR General Agronomy Guidelines"
        }


def get_mandi_prices(commodity: str = "Soybean", market: str = "Vikarabad") -> Dict[str, Any]:
    """
    Retrieves live AGMARKNET APMC market prices, MSP comparisons, arrival volumes,
    weighbridge queue status, and nearby hub recommendations.
    """
    from app.services.mandi import recommend_best_mandi_hub
    rec = recommend_best_mandi_hub(commodity=commodity, quantity_quintals=10.0)
    primary = rec.hubs_compared[0]
    for hub in rec.hubs_compared:
        if market.lower() in hub.market.lower():
            primary = hub
            break

    trend_map = {"up": "UPWARD", "down": "DOWNWARD", "stable": "STABLE"}
    nearby = [
        {
            "market": h.market,
            "modal_price": int(h.modal_price),
            "distance_km": h.distance_km,
            "weighbridge_queue_mins": h.weighbridge_queue_mins,
            "arrivals_quintals": h.arrivals_quintals,
        }
        for h in rec.hubs_compared
        if h.market != primary.market
    ]

    return {
        "commodity": primary.commodity,
        "modal_price_per_q": int(primary.modal_price),
        "min_price_per_q": int(primary.min_price),
        "max_price_per_q": int(primary.max_price),
        "msp_price_per_q": int(primary.msp_price) if primary.msp_price else None,
        "price_change_today": int(primary.price_change),
        "trend": trend_map.get(primary.trend, "STABLE"),
        "arrivals_quintals": primary.arrivals_quintals,
        "moisture_standard_pct": primary.moisture_faq_pct,
        "weighbridge_queue_mins": primary.weighbridge_queue_mins,
        "weighbridge_status": primary.weighbridge_status,
        "active_lots_count": primary.active_lots_count,
        "market_name": f"{primary.market} (Telangana)",
        "recommended_market": rec.recommended_market,
        "sell_advisory": rec.advisory,
        "nearby_comparison": nearby,
        "source": "AGMARKNET - Directorate of Marketing & Inspection (DMI)",
        "as_of": datetime.datetime.now().strftime("%Y-%m-%d 11:30 AM"),
    }


def get_pending_tasks(user_id: str) -> Dict[str, Any]:
    """
    Fetches the resident farmer's active farm tasks and checklist for the current week.
    """
    from app.services.golden_path import golden_path_service
    tasks = golden_path_service.get_tasks(user_id)
    progress = golden_path_service.get_progress(user_id)
    return {
        "user_id": user_id,
        "crop": "Soybean (JS-335)",
        "current_stage": "vegetative",
        "tasks": [
            {
                "id": t.id,
                "title": t.title,
                "category": t.action_type,
                "priority": "HIGH" if not t.completed else "MEDIUM",
                "due_date": "Today, 5:00 PM" if not t.completed else "Completed",
                "is_completed": t.completed,
            }
            for t in tasks
        ],
        "completion_rate_pct": progress.percentage,
    }


def check_scheme_eligibility(
    land_acres: float = 2.5,
    crop_name: str = "Soybean",
    village: str = "Ananthagiri",
    roles: Optional[List[str]] = None,
) -> Dict[str, Any]:
    """
    Week 16 Deterministic Scheme Matcher Tool:
    Evaluates the 25-scheme Central & Telangana catalog against land size, crop, village,
    and resident roles, explaining Why each scheme qualifies and listing required documents.
    """
    from app.services.schemes import evaluate_schemes_for_tool

    return evaluate_schemes_for_tool(
        land_acres=land_acres,
        crop_name=crop_name,
        village=village,
        roles=roles,
    )


def execute_quick_farm_action(
    user_id: str,
    action_type: str,
    notes: str = "",
    amount: Optional[float] = None
) -> Dict[str, Any]:
    """
    Executes or logs a farm activity, updates matching task completion, and records optional expense.
    """
    from app.services.golden_path import golden_path_service, _default_activity_type_for_action
    sync_res = golden_path_service.record_activity(
        user_id=user_id,
        activity_type=_default_activity_type_for_action(action_type),
        description=notes or f"Logged {action_type} via VillageNova AI conversational assistant",
        cost_incurred=float(amount or 0.0),
        action_hint=action_type,
    )
    timestamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    return {
        "success": True,
        "action_id": str(sync_res["activity"].id),
        "action_type": action_type,
        "user_id": user_id,
        "notes": notes or f"Logged {action_type} via VillageNova AI conversational assistant",
        "amount": amount,
        "completed_task_id": sync_res["completed_task_id"],
        "progress": sync_res["progress"].model_dump(),
        "timestamp": timestamp,
        "feedback_message": f"Successfully logged '{action_type}' and updated farm progress ({sync_res['progress'].percentage}%)."
    }


def search_knowledge_base(query: str, domain: Optional[str] = None) -> Dict[str, Any]:
    """
    Searches official agricultural university advisories, ICAR manuals, and government scheme gazettes
    using semantic vector search for verified factual grounding.
    """
    from app.services.knowledge import knowledge_service
    results = knowledge_service.search(query=query, top_k=2, domain=domain)
    return {
        "query": query,
        "total_results": len(results),
        "results": [r.model_dump() for r in results]
    }


def diagnose_crop_leaf(
    symptom_text: str,
    crop_name: str = "Soybean",
    crop_stage: str = "vegetative",
    image_base64: Optional[str] = None,
) -> Dict[str, Any]:
    """
    Runs the Week 12 Leaf Crop Doctor diagnostic engine across symptoms and optional leaf imagery,
    returning severity scoring, PJTSAU/ICAR remedies, and IMD rain-fastness spray warnings.
    """
    from app.services.leaf_doctor import diagnose_leaf_observation
    result = diagnose_leaf_observation(
        symptom_text=symptom_text,
        crop_name=crop_name,
        crop_stage=crop_stage,
        image_base64=image_base64,
    )
    return result.model_dump(mode="json")


def get_village_updates(
    category: Optional[str] = None,
    language: str = "en",
) -> Dict[str, Any]:
    """
    Fetches verified Panchayat, Agriculture, Education, Health, and Emergency bulletins
    for the resident's village alongside AI summaries.
    """
    from app.api.v1.village import _DEMO_BULLETINS
    from app.services.bulletin_ai import enrich_bulletin_dict

    rows = [enrich_bulletin_dict(b, default_lang=language) for b in _DEMO_BULLETINS]
    if category and category.lower() != "all":
        cat_low = category.lower()
        if cat_low == "emergency":
            rows = [r for r in rows if r.get("is_emergency") or r.get("category", "").lower() == "emergency"]
        else:
            rows = [r for r in rows if r.get("category", "").lower() == cat_low]

    return {
        "total_updates": len(rows),
        "emergency_count": sum(1 for r in rows if r.get("is_emergency")),
        "updates": [
            {
                "id": r["id"],
                "title": r["title"],
                "category": r["category"],
                "is_emergency": r["is_emergency"],
                "is_verified": r["is_verified"],
                "summary_short": r.get("summary_short"),
                "localized_summary": r.get("localized_summary"),
                "deadline_label": r.get("deadline_label"),
                "author_name": r.get("author_name"),
            }
            for r in rows[:5]
        ],
    }


def summarize_village_notice(
    title: str,
    content: str,
    category: str = "panchayat",
    language: str = "te",
) -> Dict[str, Any]:
    """
    Summarizes a Panchayat Government Order (GO) or rural announcement into short bullets,
    required documents, and localized Telugu/Hindi/English output.
    """
    from app.services.bulletin_ai import summarize_government_order
    summary = summarize_government_order(
        title=title,
        content=content,
        category=category,
        language=language,
    )
    return summary.model_dump(mode="json")


def schedule_scheme_deadline_reminder(
    scheme_code: str = "rythu_bharosa",
    days_before_deadline: int = 7,
    language: str = "te",
    channel: str = "push_and_voice",
    user_id: str = "tool_eval_user",
    resident_name: str = "Ravi",
) -> Dict[str, Any]:
    """
    Week 17 AI Voice Reminder Scheduler Tool:
    Schedules a localized voice + push deadline reminder for a government scheme and
    returns the generated spoken audio script in Telugu, Hindi, or English.
    """
    from app.schemas.scheme import SchemeReminderCreateRequest
    from app.services.reminders import scheme_tracking_service

    rem = scheme_tracking_service.schedule_reminder(
        user_id=user_id,
        scheme_identifier=scheme_code,
        payload=SchemeReminderCreateRequest(
            days_before_deadline=days_before_deadline,
            channel=channel,
            language=language,
        ),
        resident_name=resident_name,
    )
    if not rem:
        return {
            "scheduled": False,
            "error": f"Scheme '{scheme_code}' not found in catalog",
        }
    return {
        "scheduled": True,
        "reminder_id": rem.id,
        "scheme_code": rem.scheme_code,
        "scheme_title": rem.scheme_title,
        "remind_at": rem.remind_at.isoformat(),
        "channel": rem.channel,
        "language": rem.language,
        "voice_script": rem.voice_script,
        "voice_script_english": rem.voice_script_english,
        "notification_title": rem.notification_title,
        "notification_body": rem.notification_body,
    }


def generate_scheme_deadline_digest(
    user_id: str = "tool_eval_user",
    resident_name: str = "Ravi",
    village: str = "Ananthagiri",
    land_acres: float = 2.5,
    crop_name: str = "Soybean",
    language: str = "te",
    within_days: int = 120,
    roles: Optional[List[str]] = None,
) -> Dict[str, Any]:
    """
    Week 17 AI Deadline Notification Generator Tool:
    Scans eligible schemes with upcoming deadlines, generates localized voice alert scripts,
    and pushes deadline notifications into the resident's inbox.
    """
    from app.schemas.scheme import ResidentEligibilityInput
    from app.services.reminders import scheme_tracking_service

    profile = ResidentEligibilityInput(
        user_id=user_id,
        resident_name=resident_name,
        village=village,
        state="Telangana",
        roles=roles or ["farmer"],
        land_acres=land_acres,
        crop_name=crop_name,
        water_source="borewell",
    )
    digest = scheme_tracking_service.generate_deadline_alerts(
        profile=profile,
        language=language,
        within_days=within_days,
    )
    return digest.model_dump(mode="json")


def get_deworming_schedule(
    species: str = "buffalo",
    age_months: int = 36,
    lactation_stage: str = "milking",
    last_deworming_date: Optional[str] = None,
) -> Dict[str, Any]:
    """
    Week 18 Cattle Specialist Tool #1:
    Returns ICAR-NIANP age-, species-, and pregnancy-safe deworming schedules,
    anthelmintic dosing guidelines, and milk withdrawal precautions.
    """
    from datetime import date as dt_date, timedelta as dt_timedelta

    sp = (species or "buffalo").strip().lower()
    stage = (lactation_stage or "milking").strip().lower()
    today = dt_date.today()

    if last_deworming_date:
        try:
            last_dt = dt_date.fromisoformat(last_deworming_date[:10])
        except ValueError:
            last_dt = today - dt_timedelta(days=75)
    else:
        last_dt = today - dt_timedelta(days=76)

    if age_months <= 6 or stage == "calf":
        cadence_days = 30
        drug = "Piperazine Citrate (Days 10–14) / Pyrantel Pamoate or Fenbendazole oral suspension"
        dosage = "10 mg/kg body weight for Pyrantel or 5 mg/kg for Fenbendazole (single morning oral dose)"
        pregnancy_note = "Calf protocol: repeat monthly until 6 months of age, then shift to quarterly schedule."
        withdrawal_note = "Not applicable for calves; ensure colostrum & clean drinking water."
        steps = [
            "1st dose at 10–14 days age against Toxocara vitulorum (roundworms).",
            "Repeat every 30 days until 6 months of age, rotating salt under vet guidance.",
            "Give 1st FMD vaccine at 4 months and Brucellosis (S19) for female calves at 4–8 months.",
        ]
    elif stage == "pregnant":
        cadence_days = 90
        drug = "Fenbendazole 1.5g–3g Oral Bolus (Pregnancy-Safe)"
        dosage = "5 mg/kg body weight (e.g. 2.5g bolus for ~500 kg buffalo; 1.8g for ~360 kg cow) after vet check"
        pregnancy_note = (
            "SAFETY WARNING: Avoid Albendazole in the 1st trimester (teratogenic risk) and avoid "
            "Levamisole in late gestation. Use Fenbendazole only after confirming dosage with Mandal Vet."
        )
        withdrawal_note = "Zero milk withdrawal for Fenbendazole at recommended dose; confirm dry-off plan 60 days pre-calving."
        steps = [
            "Give pregnancy-safe Fenbendazole bolus early morning before green fodder.",
            "Deworm again 2–3 weeks after calving to boost peak lactation appetite.",
            "Supplement 50g/day chelated mineral mixture + bypass fat in last 60 days of pregnancy.",
        ]
    elif sp in {"goat", "sheep"}:
        cadence_days = 90
        drug = "Fenbendazole oral suspension or Ivermectin oral drench (rotate annually)"
        dosage = "Fenbendazole 5 mg/kg or Ivermectin 0.2 mg/kg body weight orally"
        pregnancy_note = "Prefer Fenbendazole for pregnant does/ewes; avoid Albendazole in early pregnancy."
        withdrawal_note = "Observe 7–14 day meat/milk withdrawal for Ivermectin; check bottle label."
        steps = [
            "Deworm entire flock together before monsoon (May–Jun) and post-monsoon (Oct–Nov).",
            "Inspect lower eyelid color (FAMACHA check) for pale anemia caused by Haemonchus worms.",
            "Avoid grazing on wet dew-covered grass early morning when worm larvae peak.",
        ]
    else:
        cadence_days = 90
        drug = "Fenbendazole (5 mg/kg) or Albendazole (7.5 mg/kg); Triclabendazole for liver fluke in marshy zones"
        dosage = "3g bolus for 450–550 kg Murrah buffalo; 1.5g–2g bolus for 300–400 kg dairy cow"
        pregnancy_note = "Confirm animal is non-pregnant before using Albendazole; switch to Fenbendazole if pregnancy suspected."
        withdrawal_note = "Albendazole: follow 72-hour milk precaution; Fenbendazole: minimal withdrawal at standard dose."
        steps = [
            "Administer early morning on empty stomach with jaggery/water for full absorption.",
            "Repeat strictly every 90 days (Pre-Monsoon, Post-Monsoon, Winter, Summer).",
            "Submit fecal sample at Mandal Vet Hospital every 6 months if animal shows rough coat or drop in milk fat.",
        ]

    next_due = last_dt + dt_timedelta(days=cadence_days)
    days_until_due = (next_due - today).days

    return {
        "species": sp,
        "age_months": age_months,
        "lactation_stage": stage,
        "recommended_anthelmintic": drug,
        "dosage_guideline": dosage,
        "cadence_days": cadence_days,
        "last_deworming_date": last_dt.isoformat(),
        "next_due_date": next_due.isoformat(),
        "days_until_due": days_until_due,
        "pregnancy_safety_note": pregnancy_note,
        "milk_withdrawal_note": withdrawal_note,
        "protocol_steps": steps,
        "source": "ICAR-IVRI & DAHD National Livestock Health Deworming Protocol",
    }


def get_seasonal_feed_guidance(
    species: str = "buffalo",
    lactation_stage: str = "milking",
    daily_milk_liters: float = 8.5,
    season: str = "monsoon_kharif",
    available_crop_residue: str = "Soybean",
) -> Dict[str, Any]:
    """
    Week 18 Cattle Specialist Tool #2:
    Computes ICAR-NDRI/NIANP balanced daily dairy rations (green fodder, dry crop-residue straw,
    concentrate mix, mineral mixture, water) adapted to season and farm residue availability.
    """
    sp = (species or "buffalo").strip().lower()
    stage = (lactation_stage or "milking").strip().lower()
    seas = (season or "monsoon_kharif").strip().lower()
    residue = (available_crop_residue or "Soybean").strip()

    if sp in {"goat", "sheep"}:
        green_kg = 2.5
        dry_kg = 0.8
        concentrate_kg = round(0.25 + (0.2 * daily_milk_liters if stage == "milking" else 0.1), 2)
        mineral_g = 15
        water_liters = 8
    else:
        maintenance_conc = 1.5 if sp == "buffalo" else 1.25
        per_liter_conc = 0.40 if sp == "buffalo" else 0.35
        pregnancy_bonus = 1.25 if stage == "pregnant" else 0.0
        milk_conc = per_liter_conc * max(0.0, daily_milk_liters) if stage == "milking" else 0.0
        concentrate_kg = round(maintenance_conc + milk_conc + pregnancy_bonus, 2)
        green_kg = 22.0 if sp == "buffalo" else 18.0
        dry_kg = 6.0 if sp == "buffalo" else 5.0
        mineral_g = 50
        water_liters = 85 if "summer" in seas else 65

    if "summer" in seas:
        seasonal_tip = (
            "Summer Heat-Stress Ration: Feed 60% of roughage during cooler evening/night hours, "
            "add 50g electrolytes + sodium bicarbonate buffer, provide shaded cool water 4x daily, and mist shed roof."
        )
    elif "winter" in seas or "rabi" in seas:
        seasonal_tip = (
            "Winter/Rabi Ration: Include berseem/lucerne legume green fodder + 100g jaggery or mustard cake "
            "for energy warmth; offer lukewarm drinking water in early morning."
        )
    else:
        seasonal_tip = (
            "Monsoon/Kharif Ration: Mix chaffed dry straw (30–40%) with lush green fodder to prevent watery dung "
            "and frothy bloat; keep fodder dry & off damp floors to avoid fungal aflatoxin contamination."
        )

    residue_tip = (
        f"Farm Synergy ({residue} Residue): Chaff sun-dried {residue} straw/bhusa to 2–3 cm pieces and blend "
        f"with green Hybrid Napier or fodder maize; avoid feeding mouldy or rain-soaked stalks."
    )

    return {
        "species": sp,
        "lactation_stage": stage,
        "daily_milk_liters": daily_milk_liters,
        "season": seas,
        "daily_ration": {
            "chaffed_green_fodder_kg": green_kg,
            "dry_fodder_straw_kg": dry_kg,
            "balanced_concentrate_mix_kg": concentrate_kg,
            "chelated_mineral_mixture_grams": mineral_g,
            "iodized_salt_grams": 30 if sp not in {"goat", "sheep"} else 8,
            "clean_drinking_water_liters": water_liters,
        },
        "feeding_schedule": [
            f"Morning (5:30 AM): {round(concentrate_kg * 0.5, 2)} kg concentrate + {round(mineral_g * 0.5)}g mineral mix during milking, followed by half chaffed green+dry fodder.",
            "Mid-day (12:30 PM): Fresh clean drinking water + dry straw / chaffed stover.",
            f"Evening (5:30 PM): {round(concentrate_kg * 0.5, 2)} kg concentrate + {round(mineral_g * 0.5)}g mineral mix, followed by evening green+dry roughage.",
        ],
        "seasonal_advisory": seasonal_tip,
        "crop_residue_synergy": residue_tip,
        "source": "ICAR-NDRI Karnal & NIANP Bengaluru Ration Balancing Guidelines",
    }


def get_veterinary_emergency_contact(
    village: str = "Ananthagiri",
    district: str = "Vikarabad",
    symptom: Optional[str] = None,
) -> Dict[str, Any]:
    """
    Week 18 Cattle Specialist Tool #3:
    Returns toll-free 1962 Pashu Sanjeevani Mobile Veterinary Unit (MVU) contacts,
    Mandal Veterinary Hospital details, safe first-aid triage, and strict vet safety guardrails.
    """
    sym = (symptom or "").strip().lower()
    if any(w in sym for w in ["bloat", "swollen stomach", "gas", "tympany"]):
        triage = [
            "Keep the animal standing upright and walk slowly if mild; DO NOT let it lie flat on its side.",
            "Withhold all green legumes, concentrate, and water until veterinarian arrives.",
            "Keep mouth open gently with a smooth wooden bit tied across the jaw to help eructation (belching) while 1962 MVU is en route.",
        ]
        urgency = "CRITICAL — Call 1962 immediately (frothy bloat can turn fatal within 1–2 hours)."
    elif any(w in sym for w in ["fmd", "mouth", "blister", "hoof", "drool", "saliva"]):
        triage = [
            "Isolate the affected animal immediately in a separate dry shade away from healthy cattle.",
            "Wash mouth and foot lesions gently with mild potassium permanganate (1:1000 light pink) solution.",
            "Offer soft gruel (rice/ragi kanjee) and clean water; notify Mandal Vet for ring vaccination.",
        ]
        urgency = "HIGH — Isolate animal & alert 1962 / Mandal Veterinary Officer."
    elif any(w in sym for w in ["mastitis", "udder", "clot", "blood in milk"]):
        triage = [
            "Strip out affected quarter gently into a separate bucket (never onto shed floor) and dispose safely.",
            "Apply clean cold-water compress to inflamed udder while awaiting vet culture/treatment.",
            "Wash milker hands & dip teats in povidone-iodine post-milking.",
        ]
        urgency = "HIGH — Prompt veterinary treatment saves permanent udder productivity."
    elif any(w in sym for w in ["calving", "labor", "delivery", "prolapse"]):
        triage = [
            "Keep animal in a clean, bedded quiet area; do NOT pull calf forcefully with ropes.",
            "Wash perineal area with clean warm water; wait max 2 hours after water-bag breaks before emergency vet intervention.",
            "Call 1962 MVU immediately if abnormal presentation or prolonged straining occurs.",
        ]
        urgency = "CRITICAL — Obstetric emergency; dispatch 1962 Mobile Veterinary Unit immediately."
    else:
        triage = [
            "Move the animal to clean shade, check rectal/ear warmth, and offer clean drinking water with electrolytes if alert.",
            "Isolate from healthy herd if high fever, nasal discharge, or sudden diarrhea is present.",
            "Keep Bharat Pashudhan ear-tag number & vaccination history ready when calling 1962.",
        ]
        urgency = "PROMPT — Dial 1962 Pashu Sanjeevani for free doorstep Mobile Veterinary Unit visit."

    return {
        "primary_helpline": "1962",
        "helpline_name": "Pashu Sanjeevani — Toll-Free 1962 Mobile Veterinary Unit (MVU)",
        "availability": "24x7 Emergency Dispatch (Free Doorstep Vet Ambulance)",
        "village": village,
        "district": district,
        "nearest_centers": [
            {
                "name": f"Mandal Veterinary Hospital, {district}",
                "distance_km": 6.2,
                "timings": "9:00 AM – 4:00 PM (Mon–Sat) + 1962 On-Call",
                "services": "Free NADCP FMD/HS Vaccines, AI Breeding, Blood & Fecal Lab, Surgery",
            },
            {
                "name": f"Primary Veterinary Sub-Centre, {village}",
                "distance_km": 1.1,
                "timings": "9:00 AM – 2:00 PM (Mon–Sat)",
                "services": "First-Aid, Deworming Bolus, Ear-Tagging, Pregnancy Diagnosis",
            },
        ],
        "urgency_level": urgency,
        "safe_first_aid_steps": triage,
        "safety_guardrail": (
            "IMPORTANT: Never inject unprescribed antibiotics, steroids, or banned oxytocin for milk letdown. "
            "Always follow registered veterinarian dosing and milk withdrawal periods."
        ),
        "source": "Department of Animal Husbandry & Dairying (DAHD) & Telangana Animal Husbandry Dept (1962 MVU)",
    }


def match_student_scholarships(
    grade_level: str = "inter_12",
    family_income_inr: int = 150000,
    is_girl_student: bool = False,
) -> Dict[str, Any]:
    """
    Week 19 Education Specialist Tool #1:
    Deterministically matches rural student scholarships (Telangana ePASS, NSP, PM-YASASVI,
    NMMS, AICTE Pragati for Girls, PJTSAU Agri-Polytechnic) with zero hallucination.
    """
    from app.services.education import (
        GRADE_LABELS,
        SCHOLARSHIP_CATALOG,
        evaluate_scholarship_match,
    )

    g = (grade_level or "inter_12").strip().lower()
    if g not in GRADE_LABELS:
        g = "inter_12"

    matched = []
    for s in SCHOLARSHIP_CATALOG:
        is_el, score, reasons = evaluate_scholarship_match(
            s,
            grade_level=g,
            family_income_inr=int(family_income_inr),
            is_girl_student=bool(is_girl_student),
        )
        if is_el:
            matched.append(
                {
                    "code": s["code"],
                    "title": s["title"],
                    "title_te": s["title_te"],
                    "benefit_label": s["benefit_label"],
                    "benefit_inr": s["benefit_inr"],
                    "deadline_label": s["deadline_label"],
                    "match_score": score,
                    "reasons": reasons,
                    "required_documents": s["required_documents"],
                    "official_url": s["official_url"],
                }
            )
    matched.sort(key=lambda item: (-item["match_score"], -item["benefit_inr"]))
    return {
        "grade_level": g,
        "grade_label": GRADE_LABELS[g],
        "family_income_inr": int(family_income_inr),
        "is_girl_student": bool(is_girl_student),
        "eligible_count": len(matched),
        "scholarships": matched[:5],
        "source": "National Scholarship Portal (NSP) & Telangana ePASS Official Guidelines 2026-27",
    }


def get_rural_career_roadmap(
    grade_level: str = "inter_12",
    interest_area: str = "agriculture",
) -> Dict[str, Any]:
    """
    Week 19 Education Specialist Tool #2:
    Returns high-demand rural youth career tracks (PJTSAU Agri-Polytechnic, Agri-Drone Pilot ITI,
    Dairy Tech Diploma, TSPSC/DSC Study Circles, CSC Digital Skills) tailored to grade & interest.
    """
    from app.services.education import CAREER_TRACKS

    g = (grade_level or "inter_12").strip().lower()
    interest = (interest_area or "agriculture").strip().lower()

    def _rank(track: Dict[str, Any]) -> Tuple[int, int]:
        blob = f"{track['title']} {track['category']} {' '.join(track['highlights'])}".lower()
        interest_hit = 0 if interest in blob else 1
        grade_hit = 0 if g in track["target_grades"] else 1
        return (interest_hit, grade_hit)

    ranked = sorted(CAREER_TRACKS, key=_rank)
    return {
        "grade_level": g,
        "interest_area": interest_area,
        "recommended_tracks": ranked[:3],
        "free_coaching_note": (
            "BC / SC / ST / Minority Telangana Study Circles provide free residential coaching, "
            "printed materials, and Sunday mock tests for POLYCET, Group-4 & DSC."
        ),
        "source": "PJTSAU, PVNRTVU, NSDC Skill India & Telangana Study Circles",
    }


def get_exam_study_plan(
    target_exam: str = "TS POLYCET / Agri-Polytechnic",
    days_remaining: int = 45,
) -> Dict[str, Any]:
    """
    Week 19 Education Specialist Tool #3:
    Builds a practical, low-stress daily study routine tailored to rural students balancing
    school/college and household responsibilities.
    """
    days = max(7, min(365, int(days_remaining)))
    return {
        "target_exam": target_exam,
        "days_remaining": days,
        "daily_schedule": [
            "Morning (5:30 AM – 6:45 AM): Core concept revision (Maths / Biology / Agri-Science) while fresh.",
            "Afternoon / Commute (15 min): VillageNova 3-question bilingual daily practice quiz.",
            "Evening (7:00 PM – 8:15 PM): Solve 20 previous-year MCQs + review mistake notebook.",
            "Sunday (9:00 AM – 11:00 AM): Full timed mock paper + Lakshmi's weak-topic checklist.",
        ],
        "key_documents_to_prepare": [
            "SSC / Inter Marks Memo",
            "Rural School Study Certificate (Classes 4–10) for Farmer/Rural Quota",
            "Updated MeeSeva Income & Community Certificate",
        ],
        "source": "Telangana SCERT & PJTSAU Exam Readiness Framework",
    }


def get_bhashini_voice_capabilities() -> Dict[str, Any]:
    """
    Week 20 Voice Specialist Tool #1:
    Returns supported Bhashini ULCA Indian languages and Raju/Lakshmi voice personas.
    """
    from app.services.bhashini_voice import bhashini_voice_service

    return bhashini_voice_service.get_languages().model_dump(mode="json")


async def synthesize_voice_advisory(
    text: str,
    language: str = "te",
    speaker: str = "auto",
) -> Dict[str, Any]:
    """
    Week 20 Voice Specialist Tool #2:
    Synthesizes a concise, localized Telugu/Hindi/English spoken advisory for Raju or Lakshmi
    with playable PCM WAV audio bytes.
    """
    from app.services.bhashini_voice import bhashini_voice_service

    res = await bhashini_voice_service.synthesize(
        text=text,
        language=language,
        speaker=speaker,
    )
    return res.model_dump(mode="json")


# Tool Declarations Manifest for Gemini and Dispatcher
TOOL_MANIFEST: List[Dict[str, Any]] = [
    {
        "name": "get_hyperlocal_weather",
        "description": "Get current weather, rain probability, precipitation timing, and spray hazard warnings for a village/mandal.",
        "parameters": {
            "type": "object",
            "properties": {
                "village": {"type": "string", "description": "Village name (e.g. Ananthagiri)"},
                "district": {"type": "string", "description": "District name (e.g. Vikarabad)"}
            },
            "required": ["village"]
        },
        "callable": get_hyperlocal_weather
    },
    {
        "name": "get_crop_stage_guidance",
        "description": "Get agronomic stage-specific recommendations, pest vulnerabilities, and field checklists for a crop.",
        "parameters": {
            "type": "object",
            "properties": {
                "crop_name": {"type": "string", "description": "Name of the crop (e.g. Soybean, Cotton)"},
                "stage": {"type": "string", "description": "Crop stage (e.g. vegetative, flowering, pod_formation)"},
                "days_since_sowing": {"type": "integer", "description": "Number of days since sowing"}
            },
            "required": ["crop_name"]
        },
        "callable": get_crop_stage_guidance
    },
    {
        "name": "get_mandi_prices",
        "description": "Get real-time APMC mandi market commodity prices, daily trends, and arrival volumes.",
        "parameters": {
            "type": "object",
            "properties": {
                "commodity": {"type": "string", "description": "Commodity name (e.g. Soybean, Cotton, Red gram)"},
                "market": {"type": "string", "description": "APMC mandi market name (e.g. Vikarabad, Tandur)"}
            },
            "required": ["commodity"]
        },
        "callable": get_mandi_prices
    },
    {
        "name": "get_pending_tasks",
        "description": "Fetch active daily farm tasks and checklists for a resident farmer.",
        "parameters": {
            "type": "object",
            "properties": {
                "user_id": {"type": "string", "description": "The resident user UUID"}
            },
            "required": ["user_id"]
        },
        "callable": get_pending_tasks
    },
    {
        "name": "check_scheme_eligibility",
        "description": "Evaluate resident eligibility for government subsidies, PM-KISAN, and agricultural schemes.",
        "parameters": {
            "type": "object",
            "properties": {
                "land_acres": {"type": "number", "description": "Farm land in acres"},
                "crop_name": {"type": "string", "description": "Active crop name"},
                "village": {"type": "string", "description": "Resident village name"}
            },
            "required": ["land_acres"]
        },
        "callable": check_scheme_eligibility
    },
    {
        "name": "execute_quick_farm_action",
        "description": "Quickly log a farm activity, mark a task done, or record an expense directly.",
        "parameters": {
            "type": "object",
            "properties": {
                "user_id": {"type": "string", "description": "The resident user UUID"},
                "action_type": {"type": "string", "description": "Action type (check_soil, inspect_leaves, irrigation, expense)"},
                "notes": {"type": "string", "description": "Optional note or observation description"},
                "amount": {"type": "number", "description": "Cost in Rupees if logging an expense"}
            },
            "required": ["user_id", "action_type"]
        },
        "callable": execute_quick_farm_action
    },
    {
        "name": "search_knowledge_base",
        "description": "Search official agricultural university advisories, ICAR manuals, and government scheme gazettes for verified grounding.",
        "parameters": {
            "type": "object",
            "properties": {
                "query": {"type": "string", "description": "Search query keywords (e.g. 'whitefly yellow mosaic soybean', 'pm kisan eligibility')"},
                "domain": {"type": "string", "description": "Optional domain filter (agronomy, schemes, weather, mandi)"}
            },
            "required": ["query"]
        },
        "callable": search_knowledge_base
    },
    {
        "name": "diagnose_crop_leaf",
        "description": "Run Leaf Crop Doctor multimodal pathology diagnosis and return PJTSAU/ICAR remedies and IMD spray safety alerts.",
        "parameters": {
            "type": "object",
            "properties": {
                "symptom_text": {"type": "string", "description": "Observed symptoms on leaves, flowers, or pods"},
                "crop_name": {"type": "string", "description": "Crop name (e.g. Soybean, Cotton)"},
                "crop_stage": {"type": "string", "description": "Current phenological stage"},
                "image_base64": {"type": "string", "description": "Optional base64-encoded photo"}
            },
            "required": ["symptom_text"]
        },
        "callable": diagnose_crop_leaf
    },
    {
        "name": "evaluate_spray_window",
        "description": "Evaluate IMD rain-fastness, wind drift, and crop-stage bee safety triggers to return safe pesticide/foliar spray windows.",
        "parameters": {
            "type": "object",
            "properties": {
                "village": {"type": "string", "description": "Village name (e.g. Ananthagiri)"},
                "crop_name": {"type": "string", "description": "Crop name (e.g. Soybean, Cotton)"},
                "crop_stage": {"type": "string", "description": "Crop stage (e.g. vegetative, flowering, pod_formation)"},
                "scenario": {"type": "string", "description": "Optional forecast scenario (default, clear_morning, high_wind, dry_spell)"}
            },
            "required": ["village"]
        },
        "callable": evaluate_spray_window
    },
    {
        "name": "get_village_updates",
        "description": "Retrieve verified Gram Panchayat, agriculture, education scholarship, health camp, and emergency alerts for the village.",
        "parameters": {
            "type": "object",
            "properties": {
                "category": {"type": "string", "description": "Optional filter: all, panchayat, agriculture, education, health, emergency"},
                "language": {"type": "string", "description": "Resident language code (en, te, hi)"}
            },
            "required": []
        },
        "callable": get_village_updates
    },
    {
        "name": "summarize_village_notice",
        "description": "Summarize a long Panchayat Government Order (GO) or notice into simple localized action bullets and document checklists.",
        "parameters": {
            "type": "object",
            "properties": {
                "title": {"type": "string", "description": "Notice title"},
                "content": {"type": "string", "description": "Full text of the government order or notice"},
                "category": {"type": "string", "description": "Category (panchayat, agriculture, education, health)"},
                "language": {"type": "string", "description": "Target summary language (en, te, hi)"}
            },
            "required": ["title", "content"]
        },
        "callable": summarize_village_notice
    },
    {
        "name": "schedule_scheme_deadline_reminder",
        "description": "Schedule a localized voice and push deadline reminder for a government scheme with spoken Telugu/Hindi/English script.",
        "parameters": {
            "type": "object",
            "properties": {
                "scheme_code": {"type": "string", "description": "Scheme code (e.g. rythu_bharosa, pm_kisan, pmfby, ts_epass)"},
                "days_before_deadline": {"type": "integer", "description": "Days before deadline to trigger reminder"},
                "language": {"type": "string", "description": "Voice script language (te, hi, en)"},
                "channel": {"type": "string", "description": "Delivery channel (push_and_voice, voice, push, sms)"},
                "user_id": {"type": "string", "description": "Resident user UUID"},
                "resident_name": {"type": "string", "description": "Resident full name"}
            },
            "required": ["scheme_code"]
        },
        "callable": schedule_scheme_deadline_reminder
    },
    {
        "name": "generate_scheme_deadline_digest",
        "description": "Generate upcoming government scheme deadline notifications and a localized voice reminder digest for the resident.",
        "parameters": {
            "type": "object",
            "properties": {
                "user_id": {"type": "string", "description": "Resident user UUID"},
                "resident_name": {"type": "string", "description": "Resident full name"},
                "village": {"type": "string", "description": "Resident village"},
                "land_acres": {"type": "number", "description": "Farm land size in acres"},
                "crop_name": {"type": "string", "description": "Active crop name"},
                "language": {"type": "string", "description": "Target language (te, hi, en)"},
                "within_days": {"type": "integer", "description": "Lookahead horizon in days"}
            },
            "required": []
        },
        "callable": generate_scheme_deadline_digest
    },
    {
        "name": "get_deworming_schedule",
        "description": "Get ICAR-NIANP livestock deworming schedule, pregnancy safety warnings, and recommended dosing intervals.",
        "parameters": {
            "type": "object",
            "properties": {
                "species": {"type": "string", "description": "Animal species: buffalo, cow, goat, sheep"},
                "age_months": {"type": "integer", "description": "Animal age in months"},
                "lactation_stage": {"type": "string", "description": "milking, pregnant, dry, calf, heifer"},
                "last_deworming_date": {"type": "string", "description": "Optional ISO date YYYY-MM-DD of previous deworming"}
            },
            "required": ["species"]
        },
        "callable": get_deworming_schedule
    },
    {
        "name": "get_seasonal_feed_guidance",
        "description": "Calculate balanced daily green fodder, dry roughage, concentrate feed, and mineral mix ration for livestock.",
        "parameters": {
            "type": "object",
            "properties": {
                "species": {"type": "string", "description": "buffalo, cow, goat, sheep"},
                "lactation_stage": {"type": "string", "description": "milking, pregnant, dry, calf"},
                "daily_milk_liters": {"type": "number", "description": "Current daily milk yield in liters"},
                "season": {"type": "string", "description": "monsoon_kharif, winter_rabi, summer"},
                "available_crop_residue": {"type": "string", "description": "Crop residue on farm (e.g. Soybean, Paddy, Maize)"}
            },
            "required": ["species"]
        },
        "callable": get_seasonal_feed_guidance
    },
    {
        "name": "get_veterinary_emergency_contact",
        "description": "Get 1962 Pashu Sanjeevani Mobile Vet helpline, nearest Mandal Vet Hospital, and safe emergency triage.",
        "parameters": {
            "type": "object",
            "properties": {
                "village": {"type": "string", "description": "Village name"},
                "district": {"type": "string", "description": "District name"},
                "symptom": {"type": "string", "description": "Observed emergency symptom (e.g. bloat, mouth blisters, fever, calving)"}
            },
            "required": ["village"]
        },
        "callable": get_veterinary_emergency_contact
    },
    {
        "name": "match_student_scholarships",
        "description": "Deterministically match rural students to eligible central & state scholarships (Telangana ePASS, NSP, PM-YASASVI, NMMS, AICTE Pragati for Girls, PJTSAU Agri-Polytechnic).",
        "parameters": {
            "type": "object",
            "properties": {
                "grade_level": {"type": "string", "description": "class_10, inter_12, iti_diploma, ug_degree, or skill_seeker"},
                "family_income_inr": {"type": "integer", "description": "Annual household income in INR"},
                "is_girl_student": {"type": "boolean", "description": "Whether matching for a girl student"}
            },
            "required": []
        },
        "callable": match_student_scholarships
    },
    {
        "name": "get_rural_career_roadmap",
        "description": "Recommend high-demand rural youth career & skill tracks (Agri-Polytechnic, Agri-Drone Pilot ITI, Dairy Tech Diploma, TSPSC/DSC, CSC Digital Operator).",
        "parameters": {
            "type": "object",
            "properties": {
                "grade_level": {"type": "string", "description": "Student grade level"},
                "interest_area": {"type": "string", "description": "agriculture, drone, dairy, govt, or digital"}
            },
            "required": []
        },
        "callable": get_rural_career_roadmap
    },
    {
        "name": "get_exam_study_plan",
        "description": "Generate a practical daily study plan and document checklist for rural competitive or diploma entrance exams.",
        "parameters": {
            "type": "object",
            "properties": {
                "target_exam": {"type": "string", "description": "Exam name (e.g. TS POLYCET, Agri-Polytechnic, EAMCET, TSPSC Group-4, DSC)"},
                "days_remaining": {"type": "integer", "description": "Days remaining before exam"}
            },
            "required": []
        },
        "callable": get_exam_study_plan
    },
    {
        "name": "get_bhashini_voice_capabilities",
        "description": "List supported Bhashini multilingual Indian speech languages (Telugu, Hindi, English, Kannada, Marathi, Tamil) and Raju/Lakshmi voice personas.",
        "parameters": {
            "type": "object",
            "properties": {},
            "required": []
        },
        "callable": get_bhashini_voice_capabilities
    },
    {
        "name": "synthesize_voice_advisory",
        "description": "Convert a rural advisory into a warm localized spoken script and playable WAV audio for Raju or Lakshmi.",
        "parameters": {
            "type": "object",
            "properties": {
                "text": {"type": "string", "description": "Advisory text to speak aloud"},
                "language": {"type": "string", "description": "Language code: te, hi, en, kn, mr, ta"},
                "speaker": {"type": "string", "description": "Voice persona: auto, raju, or lakshmi"}
            },
            "required": ["text"]
        },
        "callable": synthesize_voice_advisory
    }
]
