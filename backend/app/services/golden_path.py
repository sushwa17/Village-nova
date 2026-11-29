"""
VillageNova Week 14 Golden Path Bidirectional Sync Service.

Coordinates Today's Actions (Home/Tasks), Field Activity & Expense Logging (My Farm),
and AI Orchestrator Context Awareness into one cohesive state lifecycle across both
PostgreSQL-connected and resilient dev/demo sessions.
"""

from datetime import date, datetime, timedelta, timezone
from typing import Any, Dict, List, Optional
import uuid

from app.schemas.farm import CropActivityOut, FarmExpenseOut
from app.schemas.home import ProgressSummary, TodayActionItem
from app.services.cache import semantic_cache

# Maps task action types / keywords to normalized activity buckets.
_ACTION_MATCH_GROUPS = {
    "check_soil": {"check_soil", "irrigation", "moisture", "drainage", "water"},
    "inspect_leaves": {"inspect_leaves", "scouting", "spray", "pest", "leaf", "mosaic", "whitefly"},
    "photo_observation": {"photo_observation", "observation", "photo", "leaf_doctor"},
    "irrigation": {"irrigation", "check_soil", "drainage", "water", "moisture"},
}


def _default_activity_type_for_action(action_type: str) -> str:
    mapping = {
        "check_soil": "irrigation",
        "irrigation": "irrigation",
        "inspect_leaves": "scouting",
        "scouting": "scouting",
        "photo_observation": "scouting",
        "spray": "spray",
        "fertilizer": "fertilizer",
        "weeding": "weeding",
    }
    return mapping.get(action_type, "scouting")


class GoldenPathLedgerService:
    """
    Maintains synchronized resident tasks, farm activities, expenses, and progress state.
    When PostgreSQL is offline (or tests inject db=None), acts as the consistent single
    source of truth shared across Home, Tasks, My Farm, and Ask VillageNova AI.
    """

    def __init__(self) -> None:
        self._ledgers: Dict[str, Dict[str, Any]] = {}

    def _ensure_ledger(self, user_id: str, crop_name: str = "Soybean") -> Dict[str, Any]:
        key = str(user_id)
        if key not in self._ledgers:
            now = datetime.now(timezone.utc)
            self._ledgers[key] = {
                "crop_name": crop_name or "Soybean",
                "tasks": [
                    {
                        "id": "act_1",
                        "title": f"Check soil moisture before evening rain ({crop_name})",
                        "tag": "💧 Moisture",
                        "action_type": "check_soil",
                        "completed": False,
                        "completed_at": None,
                    },
                    {
                        "id": "act_2",
                        "title": f"Inspect {crop_name} leaves for yellow mosaic spots",
                        "tag": "🌱 Crop Health",
                        "action_type": "inspect_leaves",
                        "completed": False,
                        "completed_at": None,
                    },
                    {
                        "id": "act_3",
                        "title": f"Clear field furrow drainage ahead of evening rain ({crop_name})",
                        "tag": "🚿 Drainage",
                        "action_type": "irrigation",
                        "completed": True,
                        "completed_at": now - timedelta(hours=2),
                    },
                ],
                "activities": [
                    CropActivityOut(
                        id=uuid.UUID("22222222-2222-2222-2222-222222222221"),
                        activity_type="irrigation",
                        description="Borewell channel irrigation before sunny interval",
                        cost_incurred=0.0,
                        performed_at=now - timedelta(days=2),
                    ),
                    CropActivityOut(
                        id=uuid.UUID("22222222-2222-2222-2222-222222222222"),
                        activity_type="fertilizer",
                        description="Applied DAP (18-46-0) split basal dose",
                        cost_incurred=1450.0,
                        performed_at=now - timedelta(days=8),
                    ),
                ],
                "expenses": [
                    FarmExpenseOut(
                        id=uuid.UUID("33333333-3333-3333-3333-333333333331"),
                        category="fertilizer",
                        amount=1450.0,
                        expense_date=date.today() - timedelta(days=8),
                        notes="1 bag DAP from Vikarabad Agro Seva Kendra",
                    ),
                    FarmExpenseOut(
                        id=uuid.UUID("33333333-3333-3333-3333-333333333332"),
                        category="seeds",
                        amount=3200.0,
                        expense_date=date.today() - timedelta(days=42),
                        notes="Certified JS-335 seeds (30 kg)",
                    ),
                ],
            }
        return self._ledgers[key]

    def reset_for_onboarding(self, user_id: str, crop_name: str = "Soybean") -> None:
        key = str(user_id)
        self._ledgers.pop(key, None)
        self._ensure_ledger(key, crop_name=crop_name)
        semantic_cache.clear()

    def get_tasks(self, user_id: str, crop_name: str = "Soybean") -> List[TodayActionItem]:
        ledger = self._ensure_ledger(user_id, crop_name)
        return [
            TodayActionItem(
                id=t["id"],
                title=t["title"],
                tag=t["tag"],
                action_type=t["action_type"],
                completed=bool(t["completed"]),
            )
            for t in ledger["tasks"]
        ]

    def get_progress(self, user_id: str, crop_name: str = "Soybean") -> ProgressSummary:
        ledger = self._ensure_ledger(user_id, crop_name)
        tasks = ledger["tasks"]
        total = len(tasks)
        completed = sum(1 for t in tasks if t["completed"])
        pct = int((completed / total) * 100) if total > 0 else 0
        return ProgressSummary(completed=completed, total=total, percentage=pct)

    def get_activities(
        self,
        user_id: str,
        activity_type: Optional[str] = None,
        limit: int = 20,
        crop_name: str = "Soybean",
    ) -> List[CropActivityOut]:
        ledger = self._ensure_ledger(user_id, crop_name)
        items: List[CropActivityOut] = list(ledger["activities"])
        if activity_type:
            items = [a for a in items if a.activity_type == activity_type]
        return items[:limit]

    def get_expenses(self, user_id: str, crop_name: str = "Soybean") -> List[FarmExpenseOut]:
        ledger = self._ensure_ledger(user_id, crop_name)
        return list(ledger["expenses"])

    def get_total_expenses(self, user_id: str, crop_name: str = "Soybean") -> float:
        ledger = self._ensure_ledger(user_id, crop_name)
        return float(sum(e.amount for e in ledger["expenses"]))

    def toggle_task(
        self,
        user_id: str,
        task_id: str,
        crop_name: str = "Soybean",
    ) -> Dict[str, Any]:
        ledger = self._ensure_ledger(user_id, crop_name)
        now = datetime.now(timezone.utc)
        target = next((t for t in ledger["tasks"] if t["id"] == task_id), None)

        if target is None:
            # Fallback if toggling an unknown/DB task id without DB connectivity
            target = {
                "id": task_id,
                "title": "Check soil moisture before evening rain",
                "tag": "🌱 Crop Task",
                "action_type": "check_soil",
                "completed": False,
                "completed_at": None,
            }
            ledger["tasks"].append(target)

        target["completed"] = not bool(target["completed"])
        target["completed_at"] = now if target["completed"] else None

        logged_activity: Optional[CropActivityOut] = None
        if target["completed"]:
            logged_activity = CropActivityOut(
                id=uuid.uuid4(),
                activity_type=_default_activity_type_for_action(target["action_type"]),
                description=f"Completed action: {target['title']}",
                cost_incurred=0.0,
                performed_at=now,
            )
            ledger["activities"].insert(0, logged_activity)

        semantic_cache.clear()
        return {
            "task": TodayActionItem(
                id=target["id"],
                title=target["title"],
                tag=target["tag"],
                action_type=target["action_type"],
                completed=bool(target["completed"]),
            ),
            "activity": logged_activity,
            "progress": self.get_progress(user_id, crop_name),
        }

    def record_activity(
        self,
        user_id: str,
        activity_type: str,
        description: str,
        cost_incurred: float = 0.0,
        performed_at: Optional[datetime] = None,
        crop_name: str = "Soybean",
        action_hint: Optional[str] = None,
        activity_id: Optional[uuid.UUID] = None,
    ) -> Dict[str, Any]:
        ledger = self._ensure_ledger(user_id, crop_name)
        ts = performed_at or datetime.now(timezone.utc)
        new_act = CropActivityOut(
            id=activity_id or uuid.uuid4(),
            activity_type=activity_type,
            description=description,
            cost_incurred=float(cost_incurred or 0.0),
            performed_at=ts,
        )
        ledger["activities"].insert(0, new_act)

        if cost_incurred and cost_incurred > 0:
            ledger["expenses"].insert(
                0,
                FarmExpenseOut(
                    id=uuid.uuid4(),
                    category=activity_type if activity_type in {"fertilizer", "seeds", "labor", "water"} else "other",
                    amount=float(cost_incurred),
                    expense_date=ts.date() if isinstance(ts, datetime) else date.today(),
                    notes=description,
                ),
            )

        matched_task_id = self._auto_complete_matching_task(
            ledger=ledger,
            activity_type=activity_type,
            description=description,
            action_hint=action_hint,
            completed_at=ts,
        )
        semantic_cache.clear()

        return {
            "activity": new_act,
            "completed_task_id": matched_task_id,
            "progress": self.get_progress(user_id, crop_name),
        }

    def _auto_complete_matching_task(
        self,
        ledger: Dict[str, Any],
        activity_type: str,
        description: str,
        action_hint: Optional[str],
        completed_at: datetime,
    ) -> Optional[str]:
        tokens = {activity_type.lower()}
        if action_hint:
            tokens.add(action_hint.lower())
        desc_lower = description.lower()
        for word in ("moisture", "soil", "rain", "irrigation", "leaf", "leaves", "pest", "mosaic", "spray", "photo", "observation", "scouting"):
            if word in desc_lower:
                tokens.add(word)

        # First pass: explicit task id hint or matching uncompleted action group
        for task in ledger["tasks"]:
            if task["completed"]:
                continue
            if action_hint and task["id"] == action_hint:
                task["completed"] = True
                task["completed_at"] = completed_at
                return task["id"]

            group = _ACTION_MATCH_GROUPS.get(task["action_type"], {task["action_type"]})
            if tokens.intersection(group):
                task["completed"] = True
                task["completed_at"] = completed_at
                return task["id"]

        # Second pass: fallback complete any remaining pending task when logging general field work
        for task in ledger["tasks"]:
            if not task["completed"]:
                task["completed"] = True
                task["completed_at"] = completed_at
                return task["id"]

        return None

    def record_expense(
        self,
        user_id: str,
        category: str,
        amount: float,
        expense_date: Optional[date] = None,
        notes: Optional[str] = None,
        crop_name: str = "Soybean",
        expense_id: Optional[uuid.UUID] = None,
    ) -> FarmExpenseOut:
        ledger = self._ensure_ledger(user_id, crop_name)
        entry = FarmExpenseOut(
            id=expense_id or uuid.uuid4(),
            category=category,
            amount=float(amount),
            expense_date=expense_date or date.today(),
            notes=notes,
        )
        ledger["expenses"].insert(0, entry)
        semantic_cache.clear()
        return entry

    def get_ai_context_summary(self, user_id: str, crop_name: str = "Soybean") -> Dict[str, Any]:
        ledger = self._ensure_ledger(user_id, crop_name)
        progress = self.get_progress(user_id, crop_name)
        pending = [t["title"] for t in ledger["tasks"] if not t["completed"]]
        completed = [t["title"] for t in ledger["tasks"] if t["completed"]]
        completed_types = [t["action_type"] for t in ledger["tasks"] if t["completed"]]
        recent_activities = [
            {
                "activity_type": a.activity_type,
                "description": a.description,
                "cost_incurred": a.cost_incurred,
            }
            for a in ledger["activities"][:4]
        ]
        state_sig = f"p{progress.completed}_{progress.total}_a{len(ledger['activities'])}"
        return {
            "completed_tasks": progress.completed,
            "total_tasks": progress.total,
            "progress_percentage": progress.percentage,
            "pending_actions": pending,
            "completed_actions": completed,
            "completed_action_types": completed_types,
            "recent_activities": recent_activities,
            "state_signature": state_sig,
        }


golden_path_service = GoldenPathLedgerService()
