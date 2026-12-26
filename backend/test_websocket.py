"""Quick authenticated WebSocket check.

Usage:
    venv\\Scripts\\python.exe test_websocket.py <JWT_ACCESS_TOKEN>
"""
import asyncio
import sys
import websockets


async def test_connection(token: str):
    uri = f"ws://127.0.0.1:8000/ws?token={token}"
    try:
        async with websockets.connect(uri) as websocket:
            print("WebSocket connected successfully!")
            message = await websocket.recv()
            print("Server response:", message)
    except Exception as error:
        print("WebSocket connection failed:", error)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__.strip())
        sys.exit(1)
    asyncio.run(test_connection(sys.argv[1]))
