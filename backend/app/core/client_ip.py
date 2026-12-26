"""Which IP address a request came from."""
import ipaddress

from app.core.config import settings


def is_loopback(ip: str) -> bool:
    try:
        return ipaddress.ip_address(ip).is_loopback
    except ValueError:
        return False


def client_ip(connection) -> str:
    """Real peer address. In DEMO_MODE a request made on this PC may pretend to
    come from another address with X-Forwarded-For, so attacks can be shown."""
    peer = connection.client.host if connection.client else "unknown"
    forwarded = connection.headers.get("x-forwarded-for")
    if settings.DEMO_MODE and forwarded and is_loopback(peer):
        candidate = forwarded.split(",")[0].strip()
        try:
            ipaddress.ip_address(candidate)
            return candidate
        except ValueError:
            return peer
    return peer
