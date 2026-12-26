
from pydantic import BaseModel, EmailStr, ConfigDict


# Data required when a new user registers
class UserCreate(BaseModel):
    username: str
    email: EmailStr
    password: str


# Data returned by the API
class UserResponse(BaseModel):
    id: int
    username: str
    email: EmailStr
    is_active: bool

    model_config = ConfigDict(from_attributes=True)
    
# Data required when a user logs in
class UserLogin(BaseModel):
    email: EmailStr
    password: str


# JWT token response
class Token(BaseModel):
    access_token: str
    token_type: str


# Information stored inside the token
class TokenData(BaseModel):
    email: EmailStr | None = None

