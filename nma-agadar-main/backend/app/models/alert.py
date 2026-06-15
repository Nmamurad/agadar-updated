from enum import Enum
from typing import List, Optional
from datetime import datetime
from pydantic import BaseModel, Field


class AlertSeverity(str, Enum):
    critical = "critical"
    high     = "high"
    medium   = "medium"
    low      = "low"


class AlertCategory(str, Enum):
    earthquake = "earthquake"
    flood      = "flood"
    fire       = "fire"
    weather    = "weather"
    accident   = "accident"
    other      = "other"


class AlertStatus(str, Enum):
    active   = "active"
    resolved = "resolved"
    expired  = "expired"


class AlertCreate(BaseModel):
    title:           str
    description:     str
    category:        AlertCategory
    severity:        AlertSeverity
    latitude:        float
    longitude:       float
    radius_km:       float = Field(5.0, ge=0.1, le=500)
    affected_people: int   = 0
    source_agency:   str
    tags:            List[str] = []
    expiry_time:     Optional[datetime] = None
    image_url:       Optional[str] = None


class AlertUpdate(BaseModel):
    title:           Optional[str]           = None
    description:     Optional[str]           = None
    severity:        Optional[AlertSeverity] = None
    status:          Optional[AlertStatus]   = None
    affected_people: Optional[int]           = None
    expiry_time:     Optional[datetime]      = None
    is_verified:     Optional[bool]          = None
    image_url:       Optional[str]           = None


class AlertOut(BaseModel):
    id:              str
    title:           str
    description:     str
    category:        str
    severity:        str
    status:          str
    timestamp:       str
    expiry_time:     Optional[str]   = None
    latitude:        float
    longitude:       float
    radius_km:       float
    affected_people: int
    source_agency:   str
    tags:            List[str]
    is_verified:     bool
    image_url:       Optional[str]   = None
    distance_km:     Optional[float] = None
