"""
VillageNova Week 21 Pydantic v2 Schemas:
Offline-First Batch Sync Ingestion (POST /v1/sync/batch) & Sync Ledger Status.
"""

from datetime import datetime
from typing import Any, Dict, List, Optional
from pydantic import BaseModel, Field


class SyncMutationItem(BaseModel):
    client_mutation_id: str = Field(..., min_length=3, max_length=120)
    mutation_type: str = Field(
        ...,
        description="farm_activity | task_toggle | milk_log | milestone_toggle | scholarship_bookmark",
    )
    client_timestamp: Optional[str] = None
    payload: Dict[str, Any] = Field(default_factory=dict)


class SyncBatchRequest(BaseModel):
    device_id: str = Field(default="mobile-web-client", min_length=2, max_length=120)
    mutations: List[SyncMutationItem] = Field(..., min_length=1, max_length=100)


class SyncItemResultOut(BaseModel):
    client_mutation_id: str
    mutation_type: str
    status: str  # applied | duplicate_skipped | failed
    server_entity_id: Optional[str] = None
    message: str


class SyncRefreshedSummaryOut(BaseModel):
    farm_progress_percentage: int = 0
    completed_tasks: int = 0
    total_tasks: int = 3
    today_milk_liters: float = 0.0
    livestock_count: int = 0
    completed_study_milestones: int = 0
    total_study_milestones: int = 4
    scholarship_matches_count: int = 0


class SyncBatchResponse(BaseModel):
    batch_id: str
    device_id: str
    processed_count: int
    applied_count: int
    duplicate_count: int
    failed_count: int
    synced_at: datetime
    results: List[SyncItemResultOut] = Field(default_factory=list)
    refreshed_summary: SyncRefreshedSummaryOut


class SyncLedgerEntryOut(BaseModel):
    client_mutation_id: str
    mutation_type: str
    status: str
    server_entity_id: Optional[str] = None
    message: str
    applied_at: datetime


class SyncStatusResponse(BaseModel):
    total_synced_mutations: int
    total_batches_processed: int
    last_synced_at: Optional[datetime] = None
    supported_mutation_types: List[str] = Field(default_factory=list)
    recent_mutations: List[SyncLedgerEntryOut] = Field(default_factory=list)
