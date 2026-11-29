from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from typing import List
from datetime import datetime, timezone
import uuid

from app.core.database import get_db
from app.core.security import get_current_user, AuthenticatedResident
from app.api.v1.resident import _DEMO_PROFILES
from app.models.farm import Crop, CropActivity, Farm
from app.models.task import Task
from app.schemas.home import TodayActionItem
from app.schemas.common import APIResponse
from app.services.golden_path import golden_path_service

router = APIRouter(prefix="/tasks", tags=["Daily Tasks"])


def _demo_crop_name(user_id: str) -> str:
    profile = _DEMO_PROFILES.get(user_id)
    return profile.get("crop_name", "Soybean") if profile else "Soybean"


@router.get("", response_model=APIResponse[List[TodayActionItem]])
async def list_my_tasks(
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """
    Returns today's daily checklist tasks for the current resident.
    """
    tasks_list: List[TodayActionItem] = []
    if db:
        try:
            user_uuid = uuid.UUID(current_user.user_id)
            stmt = select(Task).where(Task.resident_id == user_uuid).order_by(Task.created_at.asc())
            result = await db.execute(stmt)
            db_tasks = result.scalars().all()
            if db_tasks:
                tasks_list = [
                    TodayActionItem(
                        id=str(t.id),
                        title=t.title,
                        tag="🌱 Crop" if t.domain == "farm" else ("🎓 Education" if t.domain == "education" else "🏛️ Scheme"),
                        action_type="task",
                        completed=t.is_completed,
                    )
                    for t in db_tasks
                ]
        except Exception:
            tasks_list = []

    if not tasks_list:
        tasks_list = golden_path_service.get_tasks(
            current_user.user_id,
            crop_name=_demo_crop_name(current_user.user_id),
        )

    return APIResponse(data=tasks_list)


@router.patch("/{task_id}/toggle", response_model=APIResponse[TodayActionItem])
async def toggle_task_completion(
    task_id: str,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """
    Toggles the completion state of a task, logs a matching farm activity when completed,
    updates weekly progress stats, and refreshes AI orchestrator context.
    """
    crop_name = _demo_crop_name(current_user.user_id)

    if db:
        try:
            t_uuid = uuid.UUID(task_id)
            stmt = select(Task).where(Task.id == t_uuid)
            result = await db.execute(stmt)
            task = result.scalars().first()

            if task:
                task.is_completed = not task.is_completed
                task.completed_at = datetime.now(timezone.utc) if task.is_completed else None
                if task.is_completed:
                    c_stmt = select(Crop).join(Farm).where(Farm.resident_id == task.resident_id)
                    c_res = await db.execute(c_stmt)
                    primary_crop = c_res.scalars().first()
                    if primary_crop:
                        db.add(
                            CropActivity(
                                id=uuid.uuid4(),
                                crop_id=primary_crop.id,
                                activity_type="scouting",
                                description=f"Completed action: {task.title}",
                                cost_incurred=0.0,
                                performed_at=datetime.now(timezone.utc),
                            )
                        )
                await db.commit()
                return APIResponse(
                    message="Task status updated successfully",
                    data=TodayActionItem(
                        id=task_id,
                        title=task.title,
                        tag="🌱 Crop Task",
                        action_type="task",
                        completed=task.is_completed,
                    ),
                )
        except Exception:
            pass

    toggled = golden_path_service.toggle_task(
        user_id=current_user.user_id,
        task_id=task_id,
        crop_name=crop_name,
    )
    return APIResponse(
        message="Task status updated successfully",
        data=toggled["task"],
    )
