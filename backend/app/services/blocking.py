import ipaddress

from sqlalchemy.orm import Session

from app.core.client_ip import is_loopback
from app.models import BlockedIP


def is_blocked(db: Session, ip: str) -> bool:
    # This PC is never locked out, or the app could not reach the server.
    if is_loopback(ip):
        return False
    return db.query(BlockedIP).filter(BlockedIP.ip == ip).first() is not None


def block(db: Session, ip: str, reason: str) -> BlockedIP:
    """Raises ValueError for something that is not a blockable address."""
    address = ipaddress.ip_address(ip)
    if address.is_loopback or address.is_unspecified:
        raise ValueError("This PC's own address cannot be blocked")
    ip = str(address)
    entry = db.query(BlockedIP).filter(BlockedIP.ip == ip).first()
    if entry is None:
        entry = BlockedIP(ip=ip, reason=reason[:200])
        db.add(entry)
        db.commit()
        db.refresh(entry)
    return entry
