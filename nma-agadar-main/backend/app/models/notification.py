from typing import Any, Dict, Optional
from pydantic import BaseModel


class NotificationOut(BaseModel):
    id:               str
    user_id:          str
    title:            str
    body:             str
    type:             str
    data:             Optional[Dict[str, Any]] = None
    created_at:       str
    read_at:          Optional[str] = None
    related_alert_id: Optional[str] = None
    is_pinned:        bool = False


class SendNotificationRequest(BaseModel):
    """Admin: broadcast a push + in-app notification."""
    title:            str
    body:             str
    type:             str = "alert"
    target_user_ids:  Optional[list[str]] = None   # None → all users
    related_alert_id: Optional[str] = None
    data:             Optional[Dict[str, Any]] = None
