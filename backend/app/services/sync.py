"""
VillageNova Week 21 Offline-First Batch Sync Engine:
Idempotent replay of queued resident mutations collected offline across
My Farm, Today's Actions, My Livestock, and Education/Scholarships.
"""

from datetime import datetime, timezone
from typing import Dict, List, Optional
import uuid

from app.schemas.livestock import MilkYieldLogRequest
from app.schemas.sync import (
    SyncBatchRequest,
    SyncBatchResponse,
    SyncItemResultOut,
    SyncLedgerEntryOut,
    SyncMutationItem,
    SyncRefreshedSummaryOut,
    SyncStatusResponse,
)
from app.services.education import education_service
from app.services.golden_path import golden_path_service
from app.services.livestock import livestock_service


SUPPORTED_MUTATION_TYPES: List[str] = [
    "farm_activity",
    "task_toggle",
    "milk_log",
    "milestone_toggle",
    "scholarship_bookmark",
]


class OfflineSyncService:
    """
    Deduplicates offline client mutations using per-resident client_mutation_id
    idempotency keys so flaky rural connectivity never double-logs milk yields,
    farm expenses, or task toggles.
    """

    def __init__(self) -> None:
        self._ledger: Dict[str, Dict[str, SyncLedgerEntryOut]] = {}
        self._history: Dict[str, List[SyncLedgerEntryOut]] = {}
        self._batch_counts: Dict[str, int] = {}
        self._last_synced: Dict[str, datetime] = {}
        self._global_batches: int = 0
        self._global_mutations_applied: int = 0
        self._global_duplicates_prevented: int = 0

    def _apply_single_mutation(
        self,
        user_id: str,
        item: SyncMutationItem,
        resident_name: str,
    ) -> SyncItemResultOut:
        mtype = item.mutation_type.strip().lower()
        p = item.payload or {}

        if mtype == "farm_activity":
            activity_type = str(p.get("activity_type") or "scouting")
            description = str(p.get("description") or "Offline logged farm activity")
            cost = float(p.get("cost_incurred") or p.get("cost") or 0.0)
            crop_name = str(p.get("crop_name") or "Soybean")
            res = golden_path_service.record_activity(
                user_id=user_id,
                activity_type=activity_type,
                description=description,
                cost_incurred=cost,
                crop_name=crop_name,
                action_hint=p.get("task_id"),
            )
            return SyncItemResultOut(
                client_mutation_id=item.client_mutation_id,
                mutation_type=mtype,
                status="applied",
                server_entity_id=str(res["activity"].id),
                message=f"Synced farm activity '{description}' (₹{cost:.0f}).",
            )

        if mtype == "task_toggle":
            task_id = str(p.get("task_id") or "")
            if not task_id:
                raise ValueError("task_toggle requires payload.task_id")
            crop_name = str(p.get("crop_name") or "Soybean")
            toggled = golden_path_service.toggle_task(
                user_id=user_id,
                task_id=task_id,
                crop_name=crop_name,
            )
            if not toggled:
                raise ValueError(f"Task '{task_id}' not found")
            return SyncItemResultOut(
                client_mutation_id=item.client_mutation_id,
                mutation_type=mtype,
                status="applied",
                server_entity_id=toggled.id,
                message=f"Synced task '{toggled.title}' -> {'completed' if toggled.completed else 'pending'}.",
            )

        if mtype == "milk_log":
            liters = float(p.get("milk_liters") or 0.0)
            if liters <= 0:
                raise ValueError("milk_log requires payload.milk_liters > 0")
            entry = livestock_service.log_milk_yield(
                user_id=user_id,
                payload=MilkYieldLogRequest(
                    livestock_id=p.get("livestock_id"),
                    milk_liters=liters,
                    milking_session=str(p.get("milking_session") or "morning"),
                    fat_percentage=(
                        float(p["fat_percentage"])
                        if p.get("fat_percentage") is not None
                        else None
                    ),
                    notes=str(p.get("notes") or "Synced from offline mobile outbox"),
                ),
            )
            return SyncItemResultOut(
                client_mutation_id=item.client_mutation_id,
                mutation_type=mtype,
                status="applied",
                server_entity_id=entry.id,
                message=f"Synced {entry.milk_liters}L milk log for {entry.animal_name} (₹{entry.estimated_payout_inr:.0f}).",
            )

        if mtype == "milestone_toggle":
            milestone_id = str(p.get("milestone_id") or "")
            if not milestone_id:
                raise ValueError("milestone_toggle requires payload.milestone_id")
            res = education_service.toggle_milestone(
                user_id=user_id,
                milestone_id=milestone_id,
                resident_name=resident_name,
            )
            return SyncItemResultOut(
                client_mutation_id=item.client_mutation_id,
                mutation_type=mtype,
                status="applied",
                server_entity_id=res.milestone.id,
                message=f"Synced study milestone '{res.milestone.title}' ({res.total_xp} XP).",
            )

        if mtype == "scholarship_bookmark":
            code = str(p.get("scholarship_code") or "")
            if not code:
                raise ValueError("scholarship_bookmark requires payload.scholarship_code")
            bm = education_service.toggle_bookmark(
                user_id=user_id,
                scholarship_code=code,
                resident_name=resident_name,
            )
            return SyncItemResultOut(
                client_mutation_id=item.client_mutation_id,
                mutation_type=mtype,
                status="applied",
                server_entity_id=bm.scholarship_code,
                message=f"Synced scholarship bookmark '{bm.title}' -> {'saved' if bm.is_bookmarked else 'removed'}.",
            )

        raise ValueError(
            f"Unsupported mutation_type '{item.mutation_type}'. "
            f"Supported: {', '.join(SUPPORTED_MUTATION_TYPES)}"
        )

    def process_batch(
        self,
        user_id: str,
        payload: SyncBatchRequest,
        resident_name: str = "Ravi",
    ) -> SyncBatchResponse:
        now = datetime.now(timezone.utc)
        user_ledger = self._ledger.setdefault(user_id, {})
        user_history = self._history.setdefault(user_id, [])

        results: List[SyncItemResultOut] = []
        applied_cnt = 0
        dup_cnt = 0
        failed_cnt = 0

        for item in payload.mutations:
            cid = item.client_mutation_id.strip()
            if cid in user_ledger:
                existing = user_ledger[cid]
                dup_cnt += 1
                self._global_duplicates_prevented += 1
                results.append(
                    SyncItemResultOut(
                        client_mutation_id=cid,
                        mutation_type=item.mutation_type,
                        status="duplicate_skipped",
                        server_entity_id=existing.server_entity_id,
                        message="Already synced earlier (idempotency protected).",
                    )
                )
                continue

            try:
                res = self._apply_single_mutation(user_id, item, resident_name=resident_name)
                applied_cnt += 1
                self._global_mutations_applied += 1
                entry = SyncLedgerEntryOut(
                    client_mutation_id=cid,
                    mutation_type=res.mutation_type,
                    status=res.status,
                    server_entity_id=res.server_entity_id,
                    message=res.message,
                    applied_at=now,
                )
                user_ledger[cid] = entry
                user_history.insert(0, entry)
                if len(user_history) > 50:
                    del user_history[50:]
                results.append(res)
            except Exception as exc:
                failed_cnt += 1
                results.append(
                    SyncItemResultOut(
                        client_mutation_id=cid,
                        mutation_type=item.mutation_type,
                        status="failed",
                        server_entity_id=None,
                        message=str(exc),
                    )
                )

        self._batch_counts[user_id] = self._batch_counts.get(user_id, 0) + 1
        self._last_synced[user_id] = now
        self._global_batches += 1

        # Refresh unified dashboard metrics in the same response for zero extra round-trips
        farm_prog = golden_path_service.get_progress(user_id)
        herd_cnt, milk_today, _ = livestock_service.get_home_counts(user_id)
        sch_cnt, _, edu_done, edu_total = education_service.get_home_counts(user_id)

        return SyncBatchResponse(
            batch_id=f"batch_{uuid.uuid4().hex[:10]}",
            device_id=payload.device_id,
            processed_count=len(results),
            applied_count=applied_cnt,
            duplicate_count=dup_cnt,
            failed_count=failed_cnt,
            synced_at=now,
            results=results,
            refreshed_summary=SyncRefreshedSummaryOut(
                farm_progress_percentage=farm_prog.percentage,
                completed_tasks=farm_prog.completed,
                total_tasks=farm_prog.total,
                today_milk_liters=milk_today,
                livestock_count=herd_cnt,
                completed_study_milestones=edu_done,
                total_study_milestones=edu_total,
                scholarship_matches_count=sch_cnt,
            ),
        )

    def get_status(self, user_id: str) -> SyncStatusResponse:
        history = self._history.get(user_id, [])
        return SyncStatusResponse(
            total_synced_mutations=len(self._ledger.get(user_id, {})),
            total_batches_processed=self._batch_counts.get(user_id, 0),
            last_synced_at=self._last_synced.get(user_id),
            supported_mutation_types=list(SUPPORTED_MUTATION_TYPES),
            recent_mutations=history[:15],
        )

    def get_admin_stats(self) -> Dict[str, Optional[int]]:
        return {
            "total_batches": self._global_batches,
            "total_mutations_applied": self._global_mutations_applied,
            "duplicates_prevented": self._global_duplicates_prevented,
            "active_synced_devices": len(self._ledger),
        }


offline_sync_service = OfflineSyncService()
