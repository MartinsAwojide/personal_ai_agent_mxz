import logging
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, WebSocket, WebSocketDisconnect
from starlette.requests import Request
from langgraph.graph import StateGraph
from sqlalchemy.ext.asyncio import AsyncSession

from app.agents.managerial_agent import create_managerial_graph
from app.agents.state import AgentState
from app.api.deps import get_current_user, get_db
from app.core.config import settings
from app.db.repositories.chat_history_repository import ChatHistoryRepository
from app.db.repositories.session_repository import SessionRepository
from app.db.repositories.user_repository import UserRepository
from app.utils.validators import parse_uuid

logger = logging.getLogger(__name__)

router = APIRouter()


def get_managerial_graph():
    graph = create_managerial_graph()
    return graph


@router.websocket("/chat")
async def chat_socket(
    websocket: WebSocket,
    graph: StateGraph = Depends(get_managerial_graph),
    db: AsyncSession = Depends(get_db),
):
    try:
        # Do not pass websocket.receive into Request: it is the ASGI body stream and must
        # not be wrapped for WebSocket, or auth may see no Cookie header. Scope alone is
        # enough for cookies, query (access_token), and headers.
        request = Request(websocket.scope)
        user = await get_current_user(
            request,
            authorization=websocket.headers.get("authorization"),
            creds=None,
            db=db,
        )
    except HTTPException:
        await websocket.close(code=4001, reason="Authentication failed")
        return
    except Exception as exc:
        logger.warning("websocket auth failed: %s", exc)
        await websocket.close(code=4001, reason="Authentication failed")
        return

    user_id_raw = user.get("user_id")
    if not user_id_raw:
        await websocket.close(code=4001, reason="User ID not found")
        return

    user_id = parse_uuid(user_id_raw, "user_id")

    await websocket.accept()

    try:
        while True:
            data = await websocket.receive_json()
            message = data.get("message")
            client_session_id = data.get("session_id")

            session_id: UUID | None = None
            if client_session_id:
                try:
                    session_id = UUID(client_session_id)
                except ValueError:
                    await websocket.send_json({"error": "Invalid session ID format"})
                    continue

            if session_id is None:
                new_session = await SessionRepository.create(db, user_id)
                session_id = new_session.id
                await websocket.send_json(
                    {"type": "session_created", "session_id": str(session_id)}
                )
            else:
                session = await SessionRepository.get_by_id(db, session_id)
                if not session or session.user_id != user_id:
                    await websocket.send_json({"error": "Invalid session ID"})
                    continue

            chat_history = await ChatHistoryRepository.get_history(db, str(session_id))

            user_row = await UserRepository.get_by_id(db, user_id)
            user_context = {
                "name": user_row.name if user_row else None,
                "email": user_row.email if user_row else None,
                "timezone": user_row.timezone if user_row else "UTC",
                "default_github_repo": user_row.default_github_repo if user_row else None,
                "default_notion_db": user_row.default_notion_db if user_row else None,
            }

            initial_state: AgentState = {
                "user_id": user_id,
                "google_id": user.get("google_id", str(user_id)),
                "user_context": user_context,
                "user_input": message,
                "session_id": str(session_id),
                "chat_history": chat_history or [],
                "needs_clarification": False,
                "validated_intent": None,
                "intent_confidence": 0.0,
                "clarification_question": None,
                "plan_id": None,
                "tasks": [],
                "task_status": {},
                "execution_order": [],
                "current_task_index": 0,
                "completed_tasks": [],
                "failed_tasks": [],
                "task_results": {},
                "final_response": None,
                "error": None,
                "iteration": 0,
                "max_iterations": settings.MAX_EXECUTION_ITERATIONS,
                "results": [],
            }

            last_step: dict = {}
            async for step in graph.astream(initial_state):
                last_step = step
                await websocket.send_json(step)

            if not last_step:
                final_response = "Sorry, I could not generate a response."
            else:
                final_step = list(last_step.values())[0]
                if isinstance(final_step, dict):
                    final_response = final_step.get("final_response") or "Completed."
                else:
                    final_response = "Completed."

            await ChatHistoryRepository.add_message(
                db, str(session_id), "user", message
            )
            await ChatHistoryRepository.add_message(
                db, str(session_id), "agent", final_response
            )

            await websocket.send_json(
                {
                    "type": "final_response",
                    "message": final_response,
                    "session_id": str(session_id),
                }
            )

    except WebSocketDisconnect:
        logger.info("WebSocket disconnected for user %s", user_id)
    except Exception as e:
        logger.exception("WebSocket error for user %s: %s", user_id, e)
        try:
            await websocket.send_text(f"An error occurred: {str(e)}")
            await websocket.close(code=1011)
        except Exception:
            pass
