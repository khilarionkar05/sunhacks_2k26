import socketio
import uvicorn
from fastapi import FastAPI
from pydantic import BaseModel
from .agents.retrieval_agent import get_answer
from fastapi.middleware.cors import CORSMiddleware

# 1. Create FastAPI App
app = FastAPI()

# 2. Create Socket.io Server (ASGI compatible)
# This allows real-time "push" notifications to your Realme phone
sio = socketio.AsyncServer(async_mode='asgi', cors_allowed_origins='*')
socket_app = socketio.ASGIApp(sio, app)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

class Query(BaseModel):
    prompt: str

# Standard HTTP Route for Questions
@app.post("/ask")
async def ask(query: Query):
    return get_answer(query.prompt)

# Internal Notification Route:
# The Ingestion Agent calls this to "Alert" the phone when it finds a new email
@app.post("/notify_new_data")
async def notify_new_data(data: dict):
    # This broadcasts the 'new_ingestion' event to the connected Flutter app
    await sio.emit("new_ingestion", data)
    return {"status": "broadcast_complete"}

# Socket Events for the Terminal
@sio.on("connect")
async def connect(sid, environ):
    print(f"📱 Phone Linked via Socket: {sid}")

@sio.on("disconnect")
async def disconnect(sid):
    print(f"🔌 Phone Unlinked: {sid}")

if __name__ == "__main__":
    # CRITICAL: We run 'socket_app' (which includes sio), not just 'app'
    print("🚀 AXON Server starting on http://0.0.0.0:8000")
    uvicorn.run(socket_app, host="0.0.0.0", port=8000)