
from pydantic import BaseModel, ConfigDict
from datetime import datetime


# Data required when recording a new threat
class ThreatCreate(BaseModel):
    device_id: int | None = None
    threat_type: str
    severity: str
    description: str | None = None
    source_ip: str | None = None


# Data returned by the API
class ThreatResponse(BaseModel):
    id: int
    user_id: int
    device_id: int | None
    threat_type: str
    severity: str
    description: str | None
    source_ip: str | None
    detected_at: datetime

    model_config = ConfigDict(from_attributes=True)


# Network flows (CICIDS2017 columns) to be checked by the AI model
class FlowBatch(BaseModel):
    flows: list[dict]
    source_ip: str | None = None
