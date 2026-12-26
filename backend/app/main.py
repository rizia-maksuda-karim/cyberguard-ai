
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse

from app.api.auth import router as auth_router
from app.api.devices import router as devices_router
from app.api.threats import router as threats_router
from app.api.phishing import router as phishing_router
from app.api.incidents import router as incidents_router
from app.api.websocket import router as websocket_router
from app.api.blocked import router as blocked_router
from app.api.canary import router as canary_router
from app.core.client_ip import client_ip
from app.core.config import settings
from app.database.connection import SessionLocal
from app.services import blocking


app = FastAPI(
    title="CyberGuard AI",
    description="Cybersecurity Threat Detection Backend",
    version="1.0.0"
)


# REFUSE EVERY REQUEST FROM A BLOCKED ADDRESS
@app.middleware("http")
async def reject_blocked(request: Request, call_next):
    with SessionLocal() as db:
        blocked = blocking.is_blocked(db, client_ip(request))
    if blocked:
        return JSONResponse({"detail": "Your IP address is blocked"}, status_code=403)
    return await call_next(request)


# REGISTER API ROUTERS
app.include_router(blocked_router)
app.include_router(canary_router)
app.include_router(auth_router)
app.include_router(devices_router)
app.include_router(threats_router)
app.include_router(phishing_router)
app.include_router(incidents_router)
app.include_router(websocket_router)

if settings.DEMO_MODE:
    from app.api.demo import router as demo_router
    from app.api.portal import router as portal_router

    app.include_router(demo_router)
    app.include_router(portal_router)


@app.get("/")
def home():
    return {"message": "Welcome to CyberGuard AI Backend!"}


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "project": "CyberGuard AI"
    }
