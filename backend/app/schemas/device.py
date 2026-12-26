
from pydantic import BaseModel, ConfigDict


# Data required when registering a device
class DeviceCreate(BaseModel):
    device_name: str
    device_type: str
    operating_system: str | None = None


# Data returned by the API
class DeviceResponse(BaseModel):
    id: int
    user_id: int
    device_name: str
    device_type: str
    operating_system: str | None
    is_active: bool

    model_config = ConfigDict(from_attributes=True)
