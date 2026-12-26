from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.database.connection import get_db
from app.models import BlockedIP, User
from app.services import blocking

router = APIRouter(prefix="/blocked-ips", tags=["Blocked IPs"])


class BlockRequest(BaseModel):
    ip: str
    reason: str = "Blocked from the app"


class BlockedResponse(BaseModel):
    ip: str
    reason: str
    blocked_at: datetime

    model_config = ConfigDict(from_attributes=True)


@router.get("/", response_model=list[BlockedResponse])
def list_blocked(db: Session = Depends(get_db), user: User = Depends(get_current_user)):
    return db.query(BlockedIP).order_by(BlockedIP.id.desc()).all()


@router.post("/", response_model=BlockedResponse, status_code=201)
def block_ip(data: BlockRequest, db: Session = Depends(get_db),
             user: User = Depends(get_current_user)):
    try:
        return blocking.block(db, data.ip, data.reason)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error))


@router.delete("/{ip}")
def unblock_ip(ip: str, db: Session = Depends(get_db),
               user: User = Depends(get_current_user)):
    deleted = db.query(BlockedIP).filter(BlockedIP.ip == ip).delete()
    db.commit()
    if not deleted:
        raise HTTPException(status_code=404, detail="This IP is not blocked")
    return {"message": f"{ip} unblocked"}
