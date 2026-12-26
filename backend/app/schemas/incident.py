
from pydantic import BaseModel, ConfigDict
from datetime import datetime


# Data required when creating an incident
class IncidentCreate(BaseModel):
    threat_log_id: int | None = None
    title: str
    description: str | None = None
    priority: str


# Data returned by the API
class IncidentResponse(BaseModel):
    id: int
    user_id: int
    threat_log_id: int | None
    title: str
    description: str | None
    status: str
    priority: str
    created_at: datetime
    updated_at: datetime

    model_config = ConfigDict(from_attributes=True)



# DATA ALLOWED WHEN UPDATING AN INCIDENT
class IncidentUpdate(BaseModel):
    status: str | None = None
    priority: str | None = None
