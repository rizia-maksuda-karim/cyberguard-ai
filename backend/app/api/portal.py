"""Simulated University Portal ("victim website") protected by CyberGuard AI.

Enabled only when DEMO_MODE=true so a student can demonstrate live attacks
against a realistic local website while watching alerts and IP blocking happen
in real time on /demo (or the Flutter app).

Honesty note: HTTP payload checks (SQLi/XSS/Path Traversal) and brute-force
counting are rule-based HTTP gateway guards — NOT the 78-feature CICIDS2017
Random Forest model. Canary Trap and Impossible Travel reuse the real existing
CyberGuard services directly.
"""
from collections import defaultdict, deque
from pathlib import Path
import re
import time

from anyio import from_thread
from fastapi import APIRouter, Depends, HTTPException, Query, Request
from fastapi.responses import FileResponse
from pydantic import BaseModel, EmailStr
from sqlalchemy.orm import Session

from app.api.auth import password_hash
from app.core.client_ip import client_ip
from app.database.connection import get_db
from app.models import PhishingScan, User
from app.services import blocking, travel
from app.services.alerts import raise_threat
from app.services.phishing_lexical import analyze_url

router = APIRouter(prefix="/portal", tags=["Demo Victim Portal"])

PORTAL_FILE = Path(__file__).resolve().parents[1] / "static" / "portal.html"

# In-memory failed login tracker per IP (sliding 60-second window).
_FAILED_LOGINS: dict[str, deque[float]] = defaultdict(deque)
BRUTE_FORCE_LIMIT = 5
BRUTE_FORCE_WINDOW_SECONDS = 60

# Simple transparent HTTP gateway rules (demo-grade, NOT a production WAF).
_ATTACK_PATTERNS: list[tuple[str, str, int, re.Pattern[str]]] = [
    (
        "SQL Injection Probe",
        "critical",
        92,
        re.compile(
            r"(\bunion\b\s+\bselect\b|\bor\b\s+1\s*=\s*1|'--|\bdrop\b\s+\btable\b|;\s*select\b|'\s*or\s*')",
            re.IGNORECASE,
        ),
    ),
    (
        "XSS Probe",
        "critical",
        88,
        re.compile(
            r"(<\s*script\b|javascript:|onerror\s*=|onload\s*=|<\s*iframe\b)",
            re.IGNORECASE,
        ),
    ),
    (
        "Path Traversal Probe",
        "warning",
        78,
        re.compile(r"(\.\./|\.\.\\|/etc/passwd|win\.ini)", re.IGNORECASE),
    ),
]

COURSES_AND_NOTICES = [
    {
        "category": "Notice",
        "code": "ADM-2026",
        "title": "Spring 2027 Course Registration Open",
        "summary": "Students must complete advising and course registration before January 15, 2027.",
        "date": "Dec 20, 2026",
    },
    {
        "category": "Notice",
        "code": "EXM-410",
        "title": "CSE 4100 Final Project Defense Schedule",
        "summary": "Project defense slides and working prototypes must be submitted 48 hours prior to presentation.",
        "date": "Dec 18, 2026",
    },
    {
        "category": "Course",
        "code": "CSE 4100",
        "title": "Project or Thesis with Seminar Part I",
        "summary": "Capstone engineering project combining research, design, implementation, and defense.",
        "date": "Semester 7",
    },
    {
        "category": "Course",
        "code": "CSE 3205",
        "title": "Computer & Network Security",
        "summary": "Authentication, cryptography, intrusion detection, firewalls, and web application security.",
        "date": "Semester 6",
    },
    {
        "category": "Course",
        "code": "CSE 3112",
        "title": "Database Management Systems",
        "summary": "Relational schema design, SQL, transactions, indexing, and ORM best practices.",
        "date": "Semester 5",
    },
    {
        "category": "Course",
        "code": "CSE 3214",
        "title": "Machine Learning Fundamentals",
        "summary": "Supervised learning, decision trees, Random Forests, evaluation metrics, and explainability.",
        "date": "Semester 6",
    },
]


class PortalLoginRequest(BaseModel):
    email: EmailStr
    password: str


class PortalLinkRequest(BaseModel):
    url: str


def _alert_all_active_users_sync(
    db: Session,
    *,
    threat_type: str,
    severity: str,
    description: str,
    source_ip: str,
) -> int:
    users = db.query(User).filter(User.is_active).all()
    for user in users:
        from_thread.run(
            lambda uid=user.id: raise_threat(
                db,
                uid,
                threat_type=threat_type,
                severity=severity,
                description=description,
                source_ip=source_ip,
            )
        )
    return len(users)


def _detect_payload_attack(text: str) -> tuple[str, str, int, str] | None:
    for attack_name, severity, risk, pattern in _ATTACK_PATTERNS:
        match = pattern.search(text)
        if match:
            return attack_name, severity, risk, match.group(0)
    return None


@router.get("", include_in_schema=False)
@router.get("/", include_in_schema=False)
def portal_page():
    return FileResponse(PORTAL_FILE)


@router.get("/api/status")
def portal_status(request: Request):
    # If caller IP is blocked, reject_blocked middleware already returns 403 before reaching here.
    return {
        "status": "allowed",
        "visitor_ip": client_ip(request),
        "portal": "Varendra Campus Portal (Demo Target)",
    }


@router.get("/api/notices")
def portal_notices():
    return {"items": COURSES_AND_NOTICES}


@router.get("/api/search")
def portal_search(
    request: Request,
    q: str = Query(default=""),
    db: Session = Depends(get_db),
):
    ip = client_ip(request)
    hit = _detect_payload_attack(q)
    if hit is not None:
        attack_name, severity, risk, matched = hit
        description = (
            f"{attack_name} detected on University Portal, risk {risk}/100.\n"
            f"Target: GET /portal/api/search\n"
            f"Matched suspicious input: {matched}\n"
            "Rule-based HTTP gateway guard blocked this query (not executed against DB)."
        )
        _alert_all_active_users_sync(
            db,
            threat_type=attack_name,
            severity=severity,
            description=description,
            source_ip=ip,
        )
        raise HTTPException(
            status_code=400,
            detail=f"Blocked by CyberGuard HTTP Rule: {attack_name} detected in search query.",
        )

    term = q.strip().lower()
    if not term:
        return {"query": q, "items": COURSES_AND_NOTICES}

    results = [
        item
        for item in COURSES_AND_NOTICES
        if term in item["title"].lower()
        or term in item["code"].lower()
        or term in item["summary"].lower()
        or term in item["category"].lower()
    ]
    return {"query": q, "items": results}


@router.post("/api/login")
def portal_login(
    body: PortalLoginRequest,
    request: Request,
    db: Session = Depends(get_db),
):
    ip = client_ip(request)
    user = db.query(User).filter(User.email == body.email).first()

    if not user or not password_hash.verify(body.password, user.hashed_password):
        now = time.monotonic()
        bucket = _FAILED_LOGINS[ip]
        bucket.append(now)
        while bucket and now - bucket[0] > BRUTE_FORCE_WINDOW_SECONDS:
            bucket.popleft()
        attempts = len(bucket)

        if attempts >= BRUTE_FORCE_LIMIT and (attempts == BRUTE_FORCE_LIMIT or attempts % 5 == 0):
            description = (
                f"Brute force attack on University Portal, risk 92/100.\n"
                f"Target: POST /portal/api/login (attempted email: {body.email})\n"
                f"{attempts} failed login attempts from {ip} within {BRUTE_FORCE_WINDOW_SECONDS}s.\n"
                "Rule-based alert — open CyberGuard Alerts to block this IP."
            )
            _alert_all_active_users_sync(
                db,
                threat_type="Brute Force Attempt",
                severity="critical",
                description=description,
                source_ip=ip,
            )

        raise HTTPException(
            status_code=401,
            detail=f"Invalid student email or password (failed attempt #{attempts} from {ip})",
        )

    if not user.is_active:
        raise HTTPException(status_code=403, detail="Account is inactive")

    # Reset failed attempts on valid login and run real Impossible Travel check.
    _FAILED_LOGINS.pop(ip, None)
    travel.check_login(db, user.id, ip)

    return {
        "message": "Portal login successful",
        "student": {
            "id": user.id,
            "name": user.username,
            "email": user.email,
            "visitor_ip": ip,
        },
    }


@router.api_route("/api/admin-backup", methods=["GET", "POST"], include_in_schema=False)
async def portal_decoy_canary(request: Request, db: Session = Depends(get_db)):
    """Hidden decoy link embedded inside the University Portal HTML."""
    ip = client_ip(request)
    try:
        blocking.block(db, ip, "Touched University Portal canary decoy")
        action = "The IP address was blocked automatically from the portal and backend."
    except ValueError:
        action = "Not blocked: the request came from loopback (this PC)."

    description = (
        "Canary trap triggered on University Portal, risk 100/100.\n"
        f"Target: {request.method} {request.url.path} (hidden admin decoy link).\n"
        f"{action}"
    )
    for user in db.query(User).filter(User.is_active).all():
        await raise_threat(
            db,
            user.id,
            threat_type="Canary Trap",
            severity="critical",
            description=description,
            source_ip=ip,
        )
    raise HTTPException(status_code=404, detail="Not Found")


@router.post("/api/check-link")
def portal_check_link(
    body: PortalLinkRequest,
    request: Request,
    db: Session = Depends(get_db),
):
    ip = client_ip(request)
    analysis = analyze_url(body.url)
    result = analysis["scan_result"]
    risk = analysis["risk_score"]
    explanation = analysis["explanation"]

    first_user = db.query(User).filter(User.is_active).order_by(User.id.asc()).first()
    if first_user is not None:
        db.add(
            PhishingScan(
                user_id=first_user.id,
                url=body.url,
                scan_result=result,
                risk_score=risk,
                explanation=explanation,
            )
        )
        db.commit()

    if result == "Suspicious":
        _alert_all_active_users_sync(
            db,
            threat_type="Suspicious Link",
            severity="warning",
            description=(
                f"Suspicious external link submitted on University Portal, risk {risk}/100.\n"
                f"URL: {body.url}\n"
                f"{explanation}"
            ),
            source_ip=ip,
        )

    return {
        "url": body.url,
        "scan_result": result,
        "risk_score": risk,
        "explanation": explanation,
        "signals": analysis["signals"],
        "entropy": analysis["entropy"],
    }

