"""
VillageNova Week 21 Supervisor Admin API Foundation (ready for Week 22 Next.js Admin Portal):
Live platform telemetry across Offline Sync, AI Guardrails, Bhashini Voice Pipeline,
Government Schemes, and Gram Panchayat Bulletin Verification & Moderation.
"""

from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
import uuid

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field

from app.agents.guardrails import hallucination_guardrail
from app.api.v1.village import _DEMO_BULLETINS
from app.core.security import AuthenticatedResident, get_current_user
from app.schemas.common import APIResponse
from app.services.bhashini_voice import bhashini_voice_service
from app.services.cache import semantic_cache
from app.services.schemes import SCHEMES_CATALOG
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


@router.get("/overview", response_model=APIResponse[Dict[str, Any]])
async def get_admin_overview(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Aggregated Supervisor Dashboard Telemetry (Week 21–22):
    Combines offline sync volume, Bhashini voice latency, AI hallucination guardrail pass rates,
    semantic cache hit ratios, scheme catalog coverage, and bulletin moderation counts.
    """
    voice_stats = bhashini_voice_service.get_telemetry().model_dump(mode="json")
    sync_stats = offline_sync_service.get_admin_stats()
    guardrail_stats = hallucination_guardrail.get_audit_report()
    cache_stats = semantic_cache.get_stats()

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
            "recent_admin_actions": _ADMIN_AUDIT_LOG[:10],
        }
    )


@router.get("/guardrails", response_model=APIResponse[Dict[str, Any]])
async def get_ai_guardrail_audits(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns detailed AI hallucination guardrail telemetry and recent audited responses."""
    return APIResponse(data=hallucination_guardrail.get_audit_report())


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
    audit_id = f"aud_{uuid.uuid4().hex[:10]}"
    record = {
        "audit_id": audit_id,
        "action_type": "verify_bulletin",
        "target_entity_id": bulletin_id,
        "supervisor_id": str(current_user.user_id),
        "verified": bool(payload.verified),
        "notes": payload.supervisor_notes,
        "created_at": now.isoformat(),
    }
    _ADMIN_AUDIT_LOG.insert(0, record)

    return APIResponse(
        data=BulletinVerifyResponse(
            audit_id=audit_id,
            bulletin_id=bulletin_id,
            title=str(target.get("title", "Village Notice")),
            is_verified=bool(payload.verified),
            verified_by=str(current_user.user_id),
            supervisor_notes=payload.supervisor_notes,
            verified_at=now,
        )
    )
