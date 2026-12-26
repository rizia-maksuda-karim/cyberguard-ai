from sqlalchemy.orm import Session

from app.core.connection_manager import manager
from app.models import ThreatLog


async def raise_threat(db: Session, user_id: int, **fields) -> ThreatLog:
    """Save a threat and push it to that user's open apps."""
    threat = ThreatLog(user_id=user_id, **fields)
    db.add(threat)
    db.commit()
    db.refresh(threat)
    await manager.send_personal_message(user_id, {
        "type": "new_threat",
        "message": "CyberGuard AI: A new threat has been detected!",
        "threat_id": threat.id,
        "threat_type": threat.threat_type,
        "severity": threat.severity,
    })
    return threat
