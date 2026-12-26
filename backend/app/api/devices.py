
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.database.connection import get_db
from app.models import Device, User
from app.schemas import DeviceCreate, DeviceResponse
from app.api.dependencies import get_current_user


router = APIRouter(
    prefix="/devices",
    tags=["Devices"]
)


# REGISTER A NEW DEVICE
@router.post(
    "/",
    response_model=DeviceResponse,
    status_code=status.HTTP_201_CREATED
)
def create_device(
    device_data: DeviceCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    new_device = Device(
        device_name=device_data.device_name,
        device_type=device_data.device_type,
        operating_system=device_data.operating_system,
        user_id=current_user.id
    )

    db.add(new_device)
    db.commit()
    db.refresh(new_device)

    return new_device


# GET ALL DEVICES OF THE LOGGED-IN USER
@router.get(
    "/",
    response_model=list[DeviceResponse]
)
def get_my_devices(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    devices = db.query(Device).filter(
        Device.user_id == current_user.id
    ).all()

    return devices


# GET A SINGLE DEVICE BY ID
@router.get(
    "/{device_id}",
    response_model=DeviceResponse
)
def get_device(
    device_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    device = db.query(Device).filter(
        Device.id == device_id,
        Device.user_id == current_user.id
    ).first()

    if not device:
        raise HTTPException(
            status_code=404,
            detail="Device not found"
        )

    return device


# UPDATE DEVICE INFORMATION
@router.put(
    "/{device_id}",
    response_model=DeviceResponse
)
def update_device(
    device_id: int,
    device_data: DeviceCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    device = db.query(Device).filter(
        Device.id == device_id,
        Device.user_id == current_user.id
    ).first()

    if not device:
        raise HTTPException(
            status_code=404,
            detail="Device not found"
        )

    device.device_name = device_data.device_name
    device.device_type = device_data.device_type
    device.operating_system = device_data.operating_system

    db.commit()
    db.refresh(device)

    return device


# DELETE A DEVICE
@router.delete("/{device_id}")
def delete_device(
    device_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    device = db.query(Device).filter(
        Device.id == device_id,
        Device.user_id == current_user.id
    ).first()

    if not device:
        raise HTTPException(
            status_code=404,
            detail="Device not found"
        )

    db.delete(device)
    db.commit()

    return {
        "message": "Device deleted successfully"
    }
