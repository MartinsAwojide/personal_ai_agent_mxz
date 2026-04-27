from __future__ import annotations

import uuid
from datetime import datetime, timezone
from typing import Any

from app.db.models.plan import ExecutionPlan
from app.db.models.task import Task
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from sqlalchemy import delete
from uuid import UUID

from app.db.session import async_session_factory, async_session_scope


def _task_to_dict(task) -> dict[str, Any]:
    tid = str(task.id)
    params = dict(task.parameters or {})
    return {
        "id": tid,
        "task_id": tid,
        "step": task.step,
        "description": task.description,
        "mcp_server": task.mcp_server,
        "tool": task.tool,
        "parameters": params,
        "arguments": params,
        "depends_on": list(task.depends_on or []),
        "status": task.status,
    }


def _sync_plan_aggregate_status(row: ExecutionPlan) -> None:
    """Align execution_plans.status and completed_at with task_status + execution_order."""
    ts = dict(row.task_status or {})
    order = [str(x) for x in (row.execution_order or [])]
    if not order:
        order = list(ts.keys())
    if not order:
        return

    states = [ts.get(tid) for tid in order]
    if any(s == "failed" for s in states):
        row.status = "failed"
        row.completed_at = None
        return
    if all(s == "completed" for s in states):
        row.status = "completed"
        if row.completed_at is None:
            row.completed_at = datetime.now(timezone.utc)
        return
    if any(s in ("in_progress", "running") for s in states if s):
        row.status = "running"
        row.completed_at = None
        return
    if any(s == "completed" for s in states):
        row.status = "running"
        row.completed_at = None
        return
    row.status = "pending"
    row.completed_at = None


def recompute_plan_row_status(row: ExecutionPlan) -> None:
    """Public entry: align plan row status with task_status JSON (for list/detail reads)."""
    _sync_plan_aggregate_status(row)


def _plan_to_dict(row: ExecutionPlan) -> dict[str, Any]:
    ts = dict(row.task_status or {})
    tasks_out = []
    for t in row.tasks or []:
        d = _task_to_dict(t)
        d["status"] = ts.get(d["id"], d["status"])
        tasks_out.append(d)
    return {
        "id": str(row.id),
        "user_id": str(row.user_id),
        "session_id": row.session_id,
        "intent_type": row.intent_type,
        "status": row.status,
        "tasks": tasks_out,
        "task_status": ts,
        "task_results": dict(row.task_results or {}),
        "task_errors": dict(row.task_errors or {}),
        "execution_order": list(row.execution_order or []),
        "created_at": row.created_at,
        "updated_at": row.updated_at,
        "completed_at": row.completed_at,
    }

        
class PlanRepository:
    recompute_row_status = staticmethod(recompute_plan_row_status)

    @staticmethod
    async def get(plan_id: str) -> dict[str, Any] | None:
        from sqlalchemy.orm import selectinload
        pid = uuid.UUID(str(plan_id))
        async with async_session_factory() as session:
            stmt = select(ExecutionPlan).where(ExecutionPlan.id == pid).options(selectinload(ExecutionPlan.tasks))
            result = await session.execute(stmt)
            row = result.scalars().first()
            if row is None:
                return None
            return _plan_to_dict(row)

    @staticmethod
    async def create(plan_data: dict[str, Any]) -> None:
        async with async_session_scope() as session:
            ep = ExecutionPlan(
                id=uuid.UUID(str(plan_data["id"])),
                user_id=uuid.UUID(str(plan_data["user_id"])),
                session_id=plan_data["session_id"],
                intent_type=plan_data["intent_type"],
                status=plan_data.get("status", "pending"),
                task_status=plan_data.get("task_status", {}),
                task_results=plan_data.get("task_results", {}),
                task_errors=plan_data.get("task_errors", {}),
                execution_order=plan_data.get("execution_order", []),
            )
            
            # Convert tasks to Task instances
            tasks = []
            for i, t_data in enumerate(plan_data.get("tasks", [])):
                # Ensure task_id is a valid UUID string
                t_id_str = str(t_data.get("task_id", uuid.uuid4()))
                
                tasks.append(Task(
                    id=uuid.UUID(t_id_str),
                    session_id=plan_data.get("session_id"),
                    plan_id=ep.id,
                    step=t_data.get("step", i + 1),
                    description=t_data.get("description", "No description provided"),
                    mcp_server=t_data.get("mcp_server", "unknown"),
                    tool=t_data.get("tool", "unknown"),
                    parameters=t_data.get("arguments", {}),
                    depends_on=t_data.get("depends_on", []),
                    status=t_data.get("status", "pending")
                ))
            ep.tasks = tasks
            session.add(ep)

    @staticmethod
    async def update_task_status(
        plan_id: str,
        task_id: str,
        status: str,
        result: Any = None,
        error: str | None = None,
    ) -> None:
        pid = uuid.UUID(str(plan_id))
        tid = uuid.UUID(str(task_id))
        async with async_session_scope() as session:
            row = await session.get(ExecutionPlan, pid)
            if row is None:
                return
            ts = dict(row.task_status or {})
            ts[task_id] = status
            row.task_status = ts
            tr = dict(row.task_results or {})
            if result is not None:
                tr[task_id] = result
            row.task_results = tr
            te = dict(row.task_errors or {})
            if error:
                te[task_id] = error
            row.task_errors = te

            task_row = await session.get(Task, tid)
            if task_row is not None and task_row.plan_id == pid:
                task_row.status = status
                if result is not None:
                    task_row.result = result
                if error:
                    task_row.error = error
                elif status == "completed":
                    task_row.error = None

            _sync_plan_aggregate_status(row)

    @staticmethod
    async def refresh_aggregate_status(plan_id: str) -> None:
        """Recompute plan.status / completed_at from task_status (fixes rows last updated before aggregate sync)."""
        pid = uuid.UUID(str(plan_id))
        async with async_session_scope() as session:
            row = await session.get(ExecutionPlan, pid)
            if row is None:
                return
            _sync_plan_aggregate_status(row)

    @staticmethod
    async def get_by_id(session: AsyncSession, plan_id: UUID):
        from sqlalchemy.orm import selectinload

        result = await session.execute(
            select(ExecutionPlan)
            .where(ExecutionPlan.id == plan_id)
            .options(selectinload(ExecutionPlan.tasks))
        )
        return result.scalars().first()

    @staticmethod
    async def get_all(session: AsyncSession, skip: int = 0, limit: int = 100):
        from sqlalchemy.orm import selectinload

        result = await session.execute(
            select(ExecutionPlan)
            .options(selectinload(ExecutionPlan.tasks))
            .order_by(ExecutionPlan.created_at.desc())
            .offset(skip)
            .limit(limit)
        )
        return result.scalars().all()

    @staticmethod
    async def update(session: AsyncSession, plan_id: UUID, **kwargs):
        plan = await PlanRepository.get_by_id(session, plan_id)
        if plan:
            for key, value in kwargs.items():
                setattr(plan, key, value)
            await session.commit()
            await session.refresh(plan)
        return plan

    @staticmethod
    async def delete_by_id(session: AsyncSession, plan_id: UUID) -> bool:
        result = await session.execute(delete(ExecutionPlan).where(ExecutionPlan.id == plan_id))
        await session.commit()
        return result.rowcount > 0
