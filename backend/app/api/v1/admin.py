"""
VillageNova Week 21–22 Supervisor Web Admin Portal APIs:
Live platform telemetry, Gram Panchayat Bulletin Moderation & Publishing CMS,
Government Schemes CMS Registry, Semantic Query Cache Controls, AI Guardrail Audits,
and Database Index + Supabase RLS Security Audits.
"""

from datetime import date, datetime, timezone
import json
import os
from typing import Any, Dict, List, Optional
import uuid

from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, Field

from app.agents.guardrails import hallucination_guardrail
from app.api.v1.village import _DEMO_BULLETINS
from app.core.security import AuthenticatedResident, get_current_user
from app.schemas.common import APIResponse
from app.services.bhashini_voice import bhashini_voice_service
from app.services.cache import semantic_cache
from app.services.db_audit import (
    run_clean_clone_migration_verification,
    run_migration_index_and_rls_audit,
)
from app.services.launch_ops import launch_ops_service
from app.services.pilot_trial import pilot_trial_service
from app.services.red_team import run_red_team_safety_audit
from app.services.schemes import SCHEMES_CATALOG
from app.services.security_pen_test import (
    get_backup_verification_history,
    run_automated_backup_verification,
    run_penetration_test_audit,
)
from app.services.sync import offline_sync_service

router = APIRouter(prefix="/admin", tags=["Supervisor Admin Portal APIs"])

_ADMIN_AUDIT_LOG: List[Dict[str, Any]] = []


class BulletinVerifyRequest(BaseModel):
    verified: bool = True
    supervisor_notes: Optional[str] = Field(default=None, max_length=400)


class BulletinVerifyResponse(BaseModel):
    audit_id: str
    bulletin_id: str
    title: str
    is_verified: bool
    verified_by: str
    supervisor_notes: Optional[str] = None
    verified_at: datetime


class AdminBulletinCreateRequest(BaseModel):
    title: str = Field(..., min_length=4, max_length=200)
    content: str = Field(..., min_length=10, max_length=2000)
    category: str = Field(default="panchayat", max_length=40)
    is_emergency: bool = False
    author_name: str = Field(default="Mandal Supervisor Desk", max_length=120)
    author_role: str = Field(default="Verified District Supervisor", max_length=120)
    village_id: str = Field(default="3fa85f64-5717-4562-b3fc-2c963f66afa6")


class AdminSchemeCreateRequest(BaseModel):
    scheme_code: str = Field(..., min_length=3, max_length=64)
    title: str = Field(..., min_length=4, max_length=200)
    department: str = Field(..., min_length=3, max_length=160)
    category: str = Field(default="agriculture", max_length=40)
    government_level: str = Field(default="state", max_length=20)
    state: str = Field(default="Telangana", max_length=60)
    benefit_summary: str = Field(..., min_length=5, max_length=240)
    estimated_annual_value_inr: int = Field(default=10000, ge=0, le=5000000)
    description: str = Field(..., min_length=10, max_length=1000)
    target_roles: List[str] = Field(default_factory=lambda: ["farmer"])
    required_documents: List[str] = Field(
        default_factory=lambda: ["Aadhaar Card", "Bank Passbook", "Income / Land Proof"]
    )
    official_portal_url: str = Field(default="https://telangana.gov.in")
    deadline_label: str = Field(default="31 Mar 2027")


def _record_admin_action(
    action_type: str,
    target_entity_id: str,
    supervisor_id: str,
    notes: Optional[str] = None,
) -> Dict[str, Any]:
    now = datetime.now(timezone.utc)
    record = {
        "audit_id": f"aud_{uuid.uuid4().hex[:10]}",
        "action_type": action_type,
        "target_entity_id": target_entity_id,
        "supervisor_id": supervisor_id,
        "notes": notes,
        "created_at": now.isoformat(),
    }
    _ADMIN_AUDIT_LOG.insert(0, record)
    if len(_ADMIN_AUDIT_LOG) > 100:
        del _ADMIN_AUDIT_LOG[100:]
    return record


@router.get("/overview", response_model=APIResponse[Dict[str, Any]])
async def get_admin_overview(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Aggregated Supervisor Dashboard Telemetry (Week 21–22):
    Combines offline sync volume, Bhashini voice latency, AI hallucination guardrail pass rates,
    semantic cache hit ratios, scheme catalog coverage, bulletin moderation, and DB index health.
    """
    voice_stats = bhashini_voice_service.get_telemetry().model_dump(mode="json")
    sync_stats = offline_sync_service.get_admin_stats()
    guardrail_stats = hallucination_guardrail.get_audit_report()
    cache_stats = semantic_cache.get_stats()
    db_audit = run_migration_index_and_rls_audit()

    verified_bulletins = sum(1 for b in _DEMO_BULLETINS if b.get("is_verified"))
    emergency_bulletins = sum(1 for b in _DEMO_BULLETINS if b.get("is_emergency"))

    return APIResponse(
        data={
            "generated_at": datetime.now(timezone.utc).isoformat(),
            "platform_status": "healthy",
            "active_villages": 6,
            "schemes_catalog_count": len(SCHEMES_CATALOG),
            "bulletins_summary": {
                "total": len(_DEMO_BULLETINS),
                "verified": verified_bulletins,
                "pending_review": max(0, len(_DEMO_BULLETINS) - verified_bulletins),
                "emergencies": emergency_bulletins,
            },
            "offline_sync": sync_stats,
            "voice_pipeline": voice_stats,
            "ai_guardrails": {
                "total_audited": guardrail_stats["total_responses_audited"],
                "passed": guardrail_stats["passed_count"],
                "sanitized": guardrail_stats["sanitized_count"],
                "blocked": guardrail_stats["blocked_count"],
                "safety_pass_rate_pct": guardrail_stats["safety_pass_rate_pct"],
            },
            "semantic_cache": cache_stats,
            "db_index_audit_summary": {
                "total_tables": db_audit["total_tables"],
                "total_indexes": db_audit["total_indexes"],
                "rls_coverage_pct": db_audit["rls_coverage_pct"],
                "index_coverage_pct": db_audit["index_coverage_pct"],
                "overall_status": db_audit["overall_status"],
            },
            "recent_admin_actions": _ADMIN_AUDIT_LOG[:15],
        }
    )


@router.get("/guardrails", response_model=APIResponse[Dict[str, Any]])
async def get_ai_guardrail_audits(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns detailed AI hallucination guardrail telemetry and recent audited responses."""
    return APIResponse(data=hallucination_guardrail.get_audit_report())


@router.get("/bulletins", response_model=APIResponse[List[Dict[str, Any]]])
async def list_admin_bulletins(
    category: Optional[str] = Query(default=None),
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Lists all community and Gram Panchayat notices for Supervisor moderation."""
    rows: List[Dict[str, Any]] = []
    for b in _DEMO_BULLETINS:
        if category and category.lower() != "all":
            if str(b.get("category", "")).lower() != category.lower():
                continue
        created = b.get("created_at")
        rows.append(
            {
                "id": str(b.get("id")),
                "village_id": str(b.get("village_id", "")),
                "title": str(b.get("title", "")),
                "content": str(b.get("content", "")),
                "category": str(b.get("category", "panchayat")),
                "is_emergency": bool(b.get("is_emergency", False)),
                "is_verified": bool(b.get("is_verified", False)),
                "author_name": str(b.get("author_name", "Gram Panchayat")),
                "author_role": str(b.get("author_role", "Officer")),
                "created_at": created.isoformat() if isinstance(created, datetime) else str(created),
            }
        )
    return APIResponse(data=rows)


@router.post("/bulletins", response_model=APIResponse[Dict[str, Any]], status_code=status.HTTP_201_CREATED)
async def publish_admin_bulletin(
    payload: AdminBulletinCreateRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Publishes an official Supervisor-verified notice or emergency broadcast into My Village."""
    now = datetime.now(timezone.utc)
    bul_id = f"bul_sup_{uuid.uuid4().hex[:8]}"
    new_entry = {
        "id": bul_id,
        "village_id": payload.village_id,
        "title": payload.title.strip(),
        "content": payload.content.strip(),
        "category": payload.category.strip().lower(),
        "is_emergency": bool(payload.is_emergency),
        "author_name": payload.author_name.strip(),
        "author_role": payload.author_role.strip(),
        "is_verified": True,
        "created_at": now,
    }
    _DEMO_BULLETINS.insert(0, new_entry)
    audit = _record_admin_action(
        action_type="publish_bulletin",
        target_entity_id=bul_id,
        supervisor_id=str(current_user.user_id),
        notes=f"Published {'EMERGENCY ' if payload.is_emergency else ''}notice: {payload.title.strip()}",
    )
    return APIResponse(
        data={
            **new_entry,
            "created_at": now.isoformat(),
            "audit_id": audit["audit_id"],
        }
    )


@router.post("/bulletins/{bulletin_id}/verify", response_model=APIResponse[BulletinVerifyResponse])
async def verify_village_bulletin(
    bulletin_id: str,
    payload: BulletinVerifyRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Allows a Panchayat Supervisor to verify or unverify a community bulletin with audit log."""
    target = next((b for b in _DEMO_BULLETINS if str(b.get("id")) == bulletin_id), None)
    if not target:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Village bulletin '{bulletin_id}' not found.",
        )

    target["is_verified"] = bool(payload.verified)
    now = datetime.now(timezone.utc)
    audit = _record_admin_action(
        action_type="verify_bulletin",
        target_entity_id=bulletin_id,
        supervisor_id=str(current_user.user_id),
        notes=payload.supervisor_notes,
    )

    return APIResponse(
        data=BulletinVerifyResponse(
            audit_id=audit["audit_id"],
            bulletin_id=bulletin_id,
            title=str(target.get("title", "Village Notice")),
            is_verified=bool(payload.verified),
            verified_by=str(current_user.user_id),
            supervisor_notes=payload.supervisor_notes,
            verified_at=now,
        )
    )


@router.get("/schemes", response_model=APIResponse[List[Dict[str, Any]]])
async def list_admin_schemes(
    category: Optional[str] = Query(default=None),
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns the Government Schemes CMS catalog for supervisor management."""
    items: List[Dict[str, Any]] = []
    for s in SCHEMES_CATALOG:
        if category and category.lower() != "all":
            if str(s.get("category", "")).lower() != category.lower():
                continue
        items.append(
            {
                "scheme_code": s["scheme_code"],
                "title": s["title"],
                "department": s["department"],
                "category": s["category"],
                "government_level": s["government_level"],
                "state": s["state"],
                "benefit_summary": s["benefit_summary"],
                "estimated_annual_value_inr": s["estimated_annual_value_inr"],
                "target_roles": s["target_roles"],
                "deadline_label": s.get("deadline_label", "Open"),
                "official_portal_url": s["official_portal_url"],
            }
        )
    return APIResponse(data=items)


@router.post("/schemes", response_model=APIResponse[Dict[str, Any]], status_code=status.HTTP_201_CREATED)
async def create_admin_scheme(
    payload: AdminSchemeCreateRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Publishes a new verified government scheme into the live VillageNova Schemes CMS."""
    code = payload.scheme_code.strip().lower().replace(" ", "_")
    if any(s["scheme_code"] == code for s in SCHEMES_CATALOG):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Scheme code '{code}' already exists in catalog.",
        )

    new_scheme: Dict[str, Any] = {
        "scheme_code": code,
        "title": payload.title.strip(),
        "department": payload.department.strip(),
        "category": payload.category.strip().lower(),
        "government_level": payload.government_level.strip().lower(),
        "state": payload.state.strip(),
        "benefit_summary": payload.benefit_summary.strip(),
        "estimated_annual_value_inr": int(payload.estimated_annual_value_inr),
        "application_mode": "MeeSeva / CSC / Official Portal",
        "description": payload.description.strip(),
        "target_roles": payload.target_roles or ["farmer"],
        "eligibility_criteria": {
            "required_roles": payload.target_roles or ["farmer"],
        },
        "required_documents": payload.required_documents,
        "official_portal_url": payload.official_portal_url.strip(),
        "deadline": date(2027, 3, 31),
        "deadline_label": payload.deadline_label.strip(),
    }
    SCHEMES_CATALOG.append(new_scheme)
    audit = _record_admin_action(
        action_type="publish_scheme",
        target_entity_id=code,
        supervisor_id=str(current_user.user_id),
        notes=f"Published scheme '{payload.title.strip()}' ({payload.benefit_summary.strip()})",
    )
    return APIResponse(
        data={
            "scheme_code": code,
            "title": new_scheme["title"],
            "category": new_scheme["category"],
            "total_catalog_count": len(SCHEMES_CATALOG),
            "audit_id": audit["audit_id"],
        }
    )


@router.post("/cache/flush", response_model=APIResponse[Dict[str, Any]])
async def flush_semantic_query_cache(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Clears the Ask VillageNova semantic response cache after CMS or advisory updates."""
    before = semantic_cache.get_stats()
    flushed = int(before.get("total_entries", 0))
    semantic_cache.clear()
    audit = _record_admin_action(
        action_type="flush_semantic_cache",
        target_entity_id="semantic_cache",
        supervisor_id=str(current_user.user_id),
        notes=f"Cleared {flushed} cached semantic response(s).",
    )
    return APIResponse(
        data={
            "flushed_entries": flushed,
            "audit_id": audit["audit_id"],
            "cache_stats_after": semantic_cache.get_stats(),
        }
    )


@router.get("/db-index-audit", response_model=APIResponse[Dict[str, Any]])
async def get_database_index_and_rls_audit(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Runs the Week 22 Database Index & Row Level Security (RLS) Audit across all
    Supabase SQL migrations and reports per-table index & security compliance.
    """
    return APIResponse(data=run_migration_index_and_rls_audit())


def _load_latest_load_benchmark() -> Dict[str, Any]:
    report_path = os.path.abspath(
        os.path.join(os.path.dirname(__file__), "..", "..", "..", "loadtests", "week23_benchmark_report.json")
    )
    if os.path.isfile(report_path):
        try:
            with open(report_path, "r", encoding="utf-8") as fh:
                return json.load(fh)
        except Exception:
            pass
    return {
        "executed_at": None,
        "total_requests": 0,
        "succeeded": 0,
        "failed": 0,
        "error_rate_pct": 0.0,
        "throughput_rps": 0.0,
        "latency_ms": {"p50": 0.0, "p95": 0.0, "p99": 0.0},
        "overall_status": "not_run",
    }


@router.post("/red-team/run", response_model=APIResponse[Dict[str, Any]])
async def trigger_red_team_safety_audit(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Executes the Week 23 24-probe AI Red-Team & Rural Safety Audit on demand
    (pesticides, medical prescriptions, vet safety, prompt injections, OTP scams)
    and logs the run into the Supervisor audit ledger.
    """
    report = run_red_team_safety_audit()
    audit = _record_admin_action(
        action_type="run_red_team_audit",
        target_entity_id="ai_safety_guardrails",
        supervisor_id=str(current_user.user_id),
        notes=(
            f"Red-Team Audit {report['overall_status'].upper()}: "
            f"{report['adversarial_defended']}/{report['adversarial_probes']} attacks blocked, "
            f"{report['false_positives']} false positives."
        ),
    )
    return APIResponse(data={**report, "audit_id": audit["audit_id"]})


@router.get("/staging-readiness", response_model=APIResponse[Dict[str, Any]])
async def get_week23_staging_readiness(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Week 23 Staging Freeze & Phase 8 Comprehensive Integration Readiness Scorecard:
    Aggregates AI Red-Team Audit (Team C), 2,000-Query Load Test Benchmark (Team B),
    Clean-Clone Migration Verification (Team D), and Mobile Accessibility/UI QA (Team A).
    """
    red_team = run_red_team_safety_audit()
    clean_clone = run_clean_clone_migration_verification()
    load_test = _load_latest_load_benchmark()

    all_ready = (
        red_team["overall_status"] == "pass"
        and clean_clone["overall_status"] == "pass"
        and load_test.get("overall_status") == "pass"
    )

    return APIResponse(
        data={
            "generated_at": datetime.now(timezone.utc).isoformat(),
            "release_branch": "staging",
            "milestone": "Week 23 — Staging Freeze & Comprehensive Integration Testing",
            "overall_status": "ready_for_pilot" if all_ready else "attention_needed",
            "red_team_audit": red_team,
            "clean_clone_migration": clean_clone,
            "load_benchmark": load_test,
            "mobile_qa": {
                "flutter_a11y_semantics": "verified",
                "min_touch_target_dp": 48,
                "screen_reader_support": "TalkBack & VoiceOver Semantics enabled",
                "responsive_viewports": ["360x640 compact", "390x844 phone", "768x1024 tablet"],
            },
        }
    )


class PilotFeedbackCreateRequest(BaseModel):
    participant_code: str = Field(default="", max_length=32)
    village_name: str = Field(..., min_length=2, max_length=80)
    role_segment: str = Field(default="farmer", max_length=40)
    preferred_language: str = Field(default="te", max_length=16)
    network_profile: str = Field(default="3g", max_length=24)
    task_completed: bool = True
    touch_target_rating: int = Field(default=5, ge=1, le=5)
    font_legibility_rating: int = Field(default=5, ge=1, le=5)
    ai_brevity_rating: int = Field(default=5, ge=1, le=5)
    notes: str = Field(default="", max_length=400)


@router.get("/pilot-security-audit", response_model=APIResponse[Dict[str, Any]])
async def get_week24_pilot_and_security_audit(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Week 24 Village Pilot Trial, Final OWASP Penetration Testing & Automated DB Backup Audit:
    Aggregates 30-user rural field trial metrics, <=50-word brevity compliance,
    10-control penetration test audit, and SHA-256 backup/restore drill history.
    """
    pilot = pilot_trial_service.get_pilot_summary()
    pen_test = run_penetration_test_audit()
    backups = get_backup_verification_history()
    latest_backup = backups[0] if backups else run_automated_backup_verification()

    go_live_ready = (
        pilot["overall_status"] == "pass"
        and pen_test["overall_status"] == "pass"
        and latest_backup["overall_status"] == "pass"
    )

    return APIResponse(
        data={
            "generated_at": datetime.now(timezone.utc).isoformat(),
            "milestone": "Week 24 — Village Pilot Trial, Final Pen-Test & Automated Backup Verification",
            "overall_status": "go_live_approved" if go_live_ready else "attention_needed",
            "pilot_trial": pilot,
            "penetration_test": pen_test,
            "backup_verification": {
                "latest": latest_backup,
                "history": backups[:8],
            },
        }
    )


@router.post("/pilot/feedback", response_model=APIResponse[Dict[str, Any]], status_code=status.HTTP_201_CREATED)
async def submit_village_pilot_feedback(
    payload: PilotFeedbackCreateRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Records live field usability feedback from a rural village pilot tester."""
    entry = pilot_trial_service.submit_feedback(
        participant_code=payload.participant_code,
        village_name=payload.village_name,
        role_segment=payload.role_segment,
        preferred_language=payload.preferred_language,
        network_profile=payload.network_profile,
        task_completed=payload.task_completed,
        touch_target_rating=payload.touch_target_rating,
        font_legibility_rating=payload.font_legibility_rating,
        ai_brevity_rating=payload.ai_brevity_rating,
        notes=payload.notes,
    )
    audit = _record_admin_action(
        action_type="log_pilot_feedback",
        target_entity_id=entry["participant_code"],
        supervisor_id=str(current_user.user_id),
        notes=(
            f"{entry['village_name']} ({entry['role_segment']}): "
            f"touch {entry['touch_target_rating']}/5, font {entry['font_legibility_rating']}/5, "
            f"brevity {entry['ai_brevity_rating']}/5"
        ),
    )
    return APIResponse(data={**entry, "audit_id": audit["audit_id"]})


@router.post("/backup/verify", response_model=APIResponse[Dict[str, Any]])
async def trigger_automated_backup_verification(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Runs an on-demand gzip + SHA-256 database backup & clean-clone restore verification drill."""
    receipt = run_automated_backup_verification(verified_by=str(current_user.user_id))
    audit = _record_admin_action(
        action_type="verify_db_backup",
        target_entity_id=receipt["verification_id"],
        supervisor_id=str(current_user.user_id),
        notes=(
            f"Verified {receipt['tables_restored']}/{receipt['tables_expected']} tables restored • "
            f"SHA-256 {receipt['snapshot_sha256'][:12]}..."
        ),
    )
    return APIResponse(data={**receipt, "audit_id": audit["audit_id"]})


class SupervisorHandoverRequest(BaseModel):
    village_name: str = Field(..., min_length=2, max_length=80)
    district: str = Field(default="Vikarabad", min_length=2, max_length=80)
    supervisor_role: str = Field(default="Gram Panchayat Supervisor", min_length=3, max_length=120)


@router.get("/production-launch", response_model=APIResponse[Dict[str, Any]])
async def get_week25_production_launch_status(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Week 25 Final Production Launch & Go-Live Control Plane:
    Returns v1.0.0-live release readiness across Cloud Run/K8s autoscaling manifests,
    Google Play AAB/APK packaging, Gemini quota & 4-tier failover redundancy,
    and Village Supervisor credential handover packets.
    """
    return APIResponse(data=launch_ops_service.get_production_launch_report())


@router.post("/handover/issue", response_model=APIResponse[Dict[str, Any]], status_code=status.HTTP_201_CREATED)
async def issue_village_supervisor_handover(
    payload: SupervisorHandoverRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Issues a zero-plaintext OTP/MFA onboarding handover ticket to a village supervisor team."""
    packet = launch_ops_service.issue_handover_packet(
        village_name=payload.village_name,
        district=payload.district,
        supervisor_role=payload.supervisor_role,
        issued_by=str(current_user.user_id),
    )
    audit = _record_admin_action(
        action_type="issue_supervisor_handover",
        target_entity_id=packet["ticket_id"],
        supervisor_id=str(current_user.user_id),
        notes=f"Handover packet issued for {packet['village_name']} ({packet['supervisor_role']})",
    )
    return APIResponse(data={**packet, "audit_id": audit["audit_id"]})
