
from fastapi import WebSocket


class ConnectionManager:

    def __init__(self):
        # Store connections separately for each user
        self.active_connections: dict[int, list[WebSocket]] = {}

    # CONNECT A USER
    async def connect(self, user_id: int, websocket: WebSocket):
        await websocket.accept()

        if user_id not in self.active_connections:
            self.active_connections[user_id] = []

        self.active_connections[user_id].append(websocket)

    # DISCONNECT A USER
    def disconnect(self, user_id: int, websocket: WebSocket):

        if user_id in self.active_connections:

            if websocket in self.active_connections[user_id]:
                self.active_connections[user_id].remove(websocket)

            if not self.active_connections[user_id]:
                del self.active_connections[user_id]

    # SEND MESSAGE TO ONE USER'S CONNECTED CLIENTS
    async def send_personal_message(self, user_id: int, message: dict):

        disconnected_clients = []

        for connection in self.active_connections.get(user_id, []):

            try:
                await connection.send_json(message)

            except Exception:
                disconnected_clients.append(connection)

        for connection in disconnected_clients:
            self.disconnect(user_id, connection)


# CREATE ONE SHARED CONNECTION MANAGER
manager = ConnectionManager()
