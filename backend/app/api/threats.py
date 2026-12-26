from app.services import explain, threat_model
from app.schemas.threat import FlowBatch

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database.connection import get_db
from app.models import ThreatLog, User
from app.schemas import ThreatCreate, ThreatResponse
from app.api.dependencies import get_current_user
from app.core.connection_manager import manager


router = APIRouter(
    prefix="/threats",
    tags=["Threats"]
)


# RECORD A NEW THREAT AND SEND PERSONAL NOTIFICATION
@router.post(
    "/",
    response_model=ThreatResponse,
    status_code=status.HTTP_201_CREATED
)
async def create_threat(
    threat_data: ThreatCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    new_threat = ThreatLog(
        user_id=current_user.id,
        device_id=threat_data.device_id,
        threat_type=threat_data.threat_type,
        severity=threat_data.severity,
        description=threat_data.description,
        source_ip=threat_data.source_ip
    )

    db.add(new_threat)
    db.commit()
    db.refresh(new_threat)

    # SEND NOTIFICATION ONLY TO THE OWNER OF THIS THREAT
    await manager.send_personal_message(
        current_user.id,
        {
            "type": "new_threat",
            "message": "CyberGuard AI: A new threat has been detected!",
            "threat_id": new_threat.id,
            "threat_type": new_threat.threat_type,
            "severity": new_threat.severity
        }
    )

    return new_threat


# GET ALL THREATS OF THE LOGGED-IN USER
@router.get(
    "/",
    response_model=list[ThreatResponse]
)
def get_my_threats(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    threats = db.query(ThreatLog).filter(
        ThreatLog.user_id == current_user.id
    ).all()

    return threats


# GET A SINGLE THREAT BY ID
@router.get(
    "/{threat_id}",
    response_model=ThreatResponse
)
def get_threat_by_id(
    threat_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    threat = db.query(ThreatLog).filter(
        ThreatLog.id == threat_id,
        ThreatLog.user_id == current_user.id
    ).first()

    if not threat:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Threat not found"
        )

    return threat


# DELETE A THREAT BY ID
@router.delete("/{threat_id}")
def delete_threat(
    threat_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    threat = db.query(ThreatLog).filter(
        ThreatLog.id == threat_id,
        ThreatLog.user_id == current_user.id
    ).first()

    if not threat:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Threat not found"
        )

    db.delete(threat)
    db.commit()

    return {
        "message": "Threat deleted successfully"
    }


# RUN THE AI MODEL ON NETWORK FLOWS AND RECORD THE ATTACKS IT FINDS
@router.post("/analyze")
async def analyze_flows(
    data: FlowBatch,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    try:
        probabilities = threat_model.predict(data.flows)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error))

    created = []

    for flow, probability in zip(data.flows, probabilities):
        if probability < 0.5:
            continue

        risk = round(probability * 100)
        port = {str(k).strip(): v for k, v in flow.items()}.get("Destination Port")

        threat = await create_threat(
            ThreatCreate(
                threat_type="Web Attack",
                severity="critical" if risk >= 80 else "warning",
                description=(
                    f"AI model flagged this flow with risk {risk}/100 "
                    f"(destination port {port}).\n"
                    + "\n".join(explain.reasons(flow))
                ),
                source_ip=data.source_ip,
            ),
            db,
            current_user,
        )
        created.append(threat.id)

    return {
        "analyzed": len(data.flows),
        "attacks": len(created),
        "threat_ids": created,
        "risk_scores": [round(p * 100) for p in probabilities],
    }
