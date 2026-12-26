"""Decoy endpoint. No real user or app ever calls it, so a hit means someone
is probing the server: risk 100, every user is alerted and the IP is banned."""
from fastapi import APIRouter, Depends, HTTPException, Request
from sqlalchemy.orm import Session

from app.core.client_ip import client_ip
from app.database.connection import get_db
from app.models import User
from app.services import blocking
from app.services.alerts import raise_threat

router = APIRouter()


@router.api_route("/api/v1/auth/hidden-canary", methods=["GET", "POST"], include_in_schema=False)
async def canary(request: Request, db: Session = Depends(get_db)):
    ip = client_ip(request)
    try:
        blocking.block(db, ip, "Touched the canary trap")
        action = "The IP address was blocked automatically."
    except ValueError:
        action = "Not blocked: the request came from this PC."

    description = (
        "Canary trap triggered, risk 100/100.\n"
        f"{request.method} {request.url.path} is a hidden decoy that no real user calls.\n"
        f"{action}"
    )
    for user in db.query(User).filter(User.is_active).all():
        await raise_threat(
            db, user.id,
            threat_type="Canary Trap", severity="critical",
            description=description, source_ip=ip,
        )
    # Look like any missing page, so the attacker learns nothing.
    raise HTTPException(status_code=404, detail="Not Found")
