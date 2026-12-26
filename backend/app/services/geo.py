"""IP address -> location.

Uses a GeoIP city database at backend/data/geoip.mmdb when there is one.
Without it only the demo addresses below have a location.
"""
import math
from pathlib import Path

DATABASE = Path(__file__).resolve().parents[2] / "data" / "geoip.mmdb"

# Reserved documentation addresses, given fixed places for demonstrations.
DEMO_PLACES = {
    "192.0.2.1": ("Rajshahi, Bangladesh", 24.3745, 88.6042),
    "192.0.2.2": ("Dhaka, Bangladesh", 23.8103, 90.4125),
    "198.51.100.1": ("London, United Kingdom", 51.5074, -0.1278),
    "203.0.113.1": ("New York, United States", 40.7128, -74.0060),
}

_reader = None
if DATABASE.exists():
    import geoip2.database

    _reader = geoip2.database.Reader(str(DATABASE))


def locate(ip: str):
    """Return (place, latitude, longitude), or None if unknown."""
    if ip in DEMO_PLACES:
        return DEMO_PLACES[ip]
    if _reader is None:
        return None
    try:
        r = _reader.city(ip)
    except Exception:
        return None
    if r.location.latitude is None:
        return None
    place = ", ".join(p for p in (r.city.name, r.country.name) if p) or "Unknown"
    return place, r.location.latitude, r.location.longitude


def distance_km(lat1, lon1, lat2, lon2) -> float:
    """Haversine distance."""
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * 6371 * math.asin(math.sqrt(a))
