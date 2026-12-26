
import asyncio
import websockets


async def listen():

    token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiI0IiwiZXhwIjoxNzk0NzQ1MTA1fQ.wNmu3B5_k7HkCqIpdWm6CA_gbxxyMS6pNeGgcdiFVkw"

    uri = f"ws://127.0.0.1:8000/ws?token={token}"

    try:
        async with websockets.connect(uri) as websocket:

            print("Client 1 authenticated successfully!")

            while True:
                message = await websocket.recv()
                print("Client 1 received:", message)

    except Exception as error:
        print("Client 1 error:", error)


asyncio.run(listen())
