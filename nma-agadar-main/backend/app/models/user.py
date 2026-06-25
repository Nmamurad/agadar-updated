from typing import List, Optional
from pydantic import BaseModel


class UserProfileUpdate(BaseModel):
    display_name:           Optional[str]       = None
    phone:                  Optional[str]        = None
    location:               Optional[str]        = None
    language:               Optional[str]        = None
    latitude:               Optional[float]      = None
    longitude:              Optional[float]      = None
    receive_notifications:  Optional[bool]       = None
    enable_location_tracking: Optional[bool]     = None
    subscribed_categories:  Optional[List[str]]  = None


class RegisterFcmTokenRequest(BaseModel):
    token: str


class CheckInCreate(BaseModel):
    latitude:  Optional[float] = None
    longitude: Optional[float] = None
    message:   Optional[str]   = None


class SosCreate(BaseModel):
    emergency_type:   str
    emergency_number: str
    latitude:         float
    longitude:        float
    contacts:         Optional[List[str]] = None
