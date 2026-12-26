
from pydantic import BaseModel, ConfigDict
from datetime import datetime


# Data required to scan a URL
class PhishingScanCreate(BaseModel):
    url: str


# Data returned after scanning
class PhishingScanResponse(BaseModel):
    id: int
    user_id: int
    url: str
    scan_result: str
    risk_score: int
    explanation: str | None
    scanned_at: datetime

    model_config = ConfigDict(from_attributes=True)
