"""
VillageNova Week 21 API Routes:
Offline-First Batch Sync Ingestion (POST /v1/sync/batch & GET /v1/sync/status).
"""

from fastapi import APIRouter, Depends

from app.api.v1.resident import _DEMO_PROFILES
from app.core.security import AuthenticatedResident, get_current_user
from app.schemas.common import APIResponse
from app.schemas.sync import SyncBatchRequest, SyncBatchResponse, SyncStatusResponse
from app.services.sync import offline_sync_service

router = APIRouter(prefix="/sync", tags=["Offline-First Batch Sync"])


def _resolve_resident_name(user_id: str) -> str:
    demo = _DEMO_PROFILES.get(user_id)
    if demo and demo.get("full_name"):
        return str(demo["full_name"])
    return "Ravi"


@router.post("/batch", response_model=APIResponse[SyncBatchResponse])
async def ingest_offline_sync_batch(
    payload: SyncBatchRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Idempotently ingests a batch of offline-queued mutations (farm activities, task toggles,
    milk logs, study milestones, scholarship bookmarks) and returns updated summary counters.
    """
    user_id = str(current_user.user_id)
    result = offline_sync_service.process_batch(
        user_id=user_id,
        payload=payload,
        resident_name=_resolve_resident_name(user_id),
    )
    return APIResponse(data=result)


@router.get("/status", response_model=APIResponse[SyncStatusResponse])
async def get_offline_sync_status(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns the resident's idempotency ledger summary and recently synced offline actions."""
    return APIResponse(data=offline_sync_service.get_status(str(current_user.user_id)))
