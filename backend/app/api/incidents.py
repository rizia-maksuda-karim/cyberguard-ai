
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database.connection import get_db
from app.models import Incident, User
from app.schemas import IncidentCreate, IncidentResponse, IncidentUpdate
from app.api.dependencies import get_current_user


router = APIRouter(
    prefix="/incidents",
    tags=["Incidents"]
)


# CREATE A NEW INCIDENT
@router.post(
    "/",
    response_model=IncidentResponse,
    status_code=status.HTTP_201_CREATED
)
def create_incident(
    incident_data: IncidentCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    new_incident = Incident(
        user_id=current_user.id,
        threat_log_id=incident_data.threat_log_id,
        title=incident_data.title,
        description=incident_data.description,
        priority=incident_data.priority
    )

    db.add(new_incident)
    db.commit()
    db.refresh(new_incident)

    return new_incident


# GET ALL INCIDENTS OF THE LOGGED-IN USER
@router.get(
    "/",
    response_model=list[IncidentResponse]
)
def get_my_incidents(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    incidents = db.query(Incident).filter(
        Incident.user_id == current_user.id
    ).all()

    return incidents


# GET A SINGLE INCIDENT BY ID
@router.get(
    "/{incident_id}",
    response_model=IncidentResponse
)
def get_incident_by_id(
    incident_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    incident = db.query(Incident).filter(
        Incident.id == incident_id,
        Incident.user_id == current_user.id
    ).first()

    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )

    return incident


# UPDATE AN INCIDENT
@router.put(
    "/{incident_id}",
    response_model=IncidentResponse
)
def update_incident(
    incident_id: int,
    incident_data: IncidentUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    incident = db.query(Incident).filter(
        Incident.id == incident_id,
        Incident.user_id == current_user.id
    ).first()

    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )

    update_data = incident_data.model_dump(exclude_unset=True)

    for key, value in update_data.items():
        setattr(incident, key, value)

    db.commit()
    db.refresh(incident)

    return incident


# DELETE AN INCIDENT BY ID
@router.delete("/{incident_id}")
def delete_incident(
    incident_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    incident = db.query(Incident).filter(
        Incident.id == incident_id,
        Incident.user_id == current_user.id
    ).first()

    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )

    db.delete(incident)
    db.commit()

    return {
        "message": "Incident deleted successfully"
    }
