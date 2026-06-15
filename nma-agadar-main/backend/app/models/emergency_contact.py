from typing import Optional
from pydantic import BaseModel


class EmergencyContactCreate(BaseModel):
    name:      str
    phone:     str
    email:     Optional[str] = None
    category:  Optional[str] = None
    latitude:  Optional[float] = None
    longitude: Optional[float] = None
    address:   Optional[str] = None


class EmergencyContactOut(BaseModel):
    id:          str
    name:        str
    phone:       str
    email:       Optional[str]  = None
    category:    Optional[str]  = None
    latitude:    Optional[float] = None
    longitude:   Optional[float] = None
    address:     Optional[str]  = None
    is_verified: bool
    created_at:  str
