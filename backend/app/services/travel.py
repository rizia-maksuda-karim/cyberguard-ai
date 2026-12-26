"""Impossible travel: two logins too far apart for the time between them."""
from datetime import datetime, timezone

from anyio import from_thread
from sqlalchemy.orm import Session

from app.models import LoginEvent
from app.services import geo
from app.services.alerts import raise_threat

MAX_SPEED_KMH = 900  # faster than a passenger plane
MIN_DISTANCE_KM = 100  # ignore nearby jumps between mobile towers


def check_login(db: Session, user_id: int, ip: str) -> None:
    """Call after a successful login, from a normal (non-async) endpoint."""
    location = geo.locate(ip)
    if location is None:
        return
    place, lat, lon = location
    previous = (
        db.query(LoginEvent)
        .filter(LoginEvent.user_id == user_id)
        .order_by(LoginEvent.id.desc())
        .first()
    )
    db.add(LoginEvent(user_id=user_id, ip=ip, place=place, latitude=lat, longitude=lon))
    db.commit()
    if previous is None:
        return

    km = geo.distance_km(previous.latitude, previous.longitude, lat, lon)
    # SQLite drops timezone info from DateTime(timezone=True), returning naive UTC.
    prev_time = previous.logged_in_at
    if prev_time.tzinfo is None:
        prev_time = prev_time.replace(tzinfo=timezone.utc)
    seconds = (datetime.now(timezone.utc) - prev_time).total_seconds()
    hours = max(seconds, 1) / 3600
    speed = km / hours
    if km < MIN_DISTANCE_KM or speed <= MAX_SPEED_KMH:
        return

    description = (
        f"Impossible travel, risk 90/100.\n"
        f"Previous login: {previous.place}\n"
        f"This login: {place}\n"
        f"{km:,.0f} km in {max(1, round(seconds / 60))} minute(s), "
        f"which needs {speed:,.0f} km/h (limit {MAX_SPEED_KMH} km/h)."
    )
    from_thread.run(
        lambda: raise_threat(
            db, user_id,
            threat_type="Impossible Travel", severity="critical",
            description=description, source_ip=ip,
        )
    )
