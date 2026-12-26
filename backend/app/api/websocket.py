
from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from sqlalchemy.orm import Session

from app.core.connection_manager import manager
from app.api.dependencies import get_user_from_token
from app.database.connection import SessionLocal
from app.core.client_ip import client_ip
from app.services import blocking


router = APIRouter(
    tags=["WebSocket"]
)


# AUTHENTICATED WEBSOCKET CONNECTION
@router.websocket("/ws")
async def websocket_endpoint(websocket: WebSocket):

    token = websocket.query_params.get("token")

    if not token:
        await websocket.close(code=1008)
        return

    db: Session = SessionLocal()
    user = None
    connected = False

    try:
        if blocking.is_blocked(db, client_ip(websocket)):
            await websocket.close(code=1008)
            return

        user = get_user_from_token(token, db)

        await manager.connect(user.id, websocket)
        connected = True

        await websocket.send_json({
            "type": "connection",
            "message": "Authenticated WebSocket connection successful",
            "user_id": user.id
        })

        while True:
            await websocket.receive_text()

    except WebSocketDisconnect:
        pass

    except Exception:
        if not connected:
            await websocket.close(code=1008)

    finally:
        if connected and user is not None:
            manager.disconnect(user.id, websocket)

        db.close()
