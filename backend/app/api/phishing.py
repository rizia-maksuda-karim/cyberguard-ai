from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database.connection import get_db
from app.models import PhishingScan, User
from app.schemas import PhishingScanCreate, PhishingScanResponse
from app.api.dependencies import get_current_user
from app.services.phishing_lexical import analyze_url


router = APIRouter(
    prefix="/phishing",
    tags=["Phishing Scan"]
)


# SCAN A URL
@router.post(
    "/scan",
    response_model=PhishingScanResponse,
    status_code=status.HTTP_201_CREATED
)
def scan_url(
    scan_data: PhishingScanCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    # Lexical & structural URL analysis (heuristic prototype;
    # ML/NLP TF-IDF model planned for Final Defense).
    analysis = analyze_url(scan_data.url)

    new_scan = PhishingScan(
        user_id=current_user.id,
        url=scan_data.url,
        scan_result=analysis["scan_result"],
        risk_score=analysis["risk_score"],
        explanation=analysis["explanation"]
    )

    db.add(new_scan)
    db.commit()
    db.refresh(new_scan)

    return new_scan


# GET ALL PHISHING SCANS OF THE LOGGED-IN USER
@router.get(
    "/",
    response_model=list[PhishingScanResponse]
)
def get_my_phishing_scans(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    scans = db.query(PhishingScan).filter(
        PhishingScan.user_id == current_user.id
    ).all()

    return scans

# GET A SINGLE PHISHING SCAN BY ID
@router.get(
    "/{scan_id}",
    response_model=PhishingScanResponse
)
def get_phishing_scan_by_id(
    scan_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    scan = db.query(PhishingScan).filter(
        PhishingScan.id == scan_id,
        PhishingScan.user_id == current_user.id
    ).first()

    if not scan:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Phishing scan not found"
        )

    return scan


# DELETE A PHISHING SCAN BY ID
@router.delete("/{scan_id}")
def delete_phishing_scan(
    scan_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    scan = db.query(PhishingScan).filter(
        PhishingScan.id == scan_id,
        PhishingScan.user_id == current_user.id
    ).first()

    if not scan:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Phishing scan not found"
        )

    db.delete(scan)
    db.commit()

    return {
        "message": "Phishing scan deleted successfully"
    }

