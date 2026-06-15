"""
Notifications Router
====================
GET    /v1/notifications                    – list current user's notifications
PATCH  /v1/notifications/{id}/read          – mark as read
POST   /v1/notifications/send               – broadcast (admin)
POST   /v1/notifications/broadcast-area     – geo-targeted broadcast (admin)
POST   /v1/notifications/fcm-token          – register/update FCM token
DELETE /v1/notifications/{id}               – delete
"""

import logging
from datetime import datetime, timezone
from typing import List

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.dependencies import get_current_user, require_admin
from app.models.notification import (
    BroadcastToAreaRequest,
    FCMTokenRequest,
    NotificationResponse,
    SendNotificationRequest,
)
from app.services import fcm_service
from app.services.firestore_service import (
    create_doc,
    delete_doc,
    get_doc,
    list_docs,
    update_doc,
)

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/notifications", tags=["Notifications"])

COLLECTION = "notifications"


def _to_response(doc: dict) -> NotificationResponse:
    return NotificationResponse(
        id=doc["id"],
        user_id=doc.get("userId", ""),
        title=doc["title"],
        body=doc["body"],
        type=doc.get("type", "alert"),
        data=doc.get("data"),
        created_at=doc.get("createdAt", ""),
        read_at=doc.get("readAt"),
        related_alert_id=doc.get("relatedAlertId"),
        is_pinned=doc.get("isPinned", False),
    )


# ── Routes ────────────────────────────────────────────────────────────────

@router.get("", response_model=dict)
async def get_notifications(
    limit: int = Query(50, le=200),
    user: dict = Depends(get_current_user),
):
    docs = list_docs(
        COLLECTION,
        filters=[("userId", "==", user["uid"])],
        order_by="createdAt",
        limit=limit,
    )
    notifications = [_to_response(d) for d in docs]
    # Sort: pinned first, then by date (newest first)
    notifications.sort(key=lambda n: (not n.is_pinned, n.created_at), reverse=False)
    return {
        "notifications": [n.model_dump() for n in notifications],
        "unread_count": sum(1 for n in notifications if n.read_at is None),
    }


@router.patch("/{notification_id}/read", response_model=dict)
async def mark_as_read(notification_id: str, user: dict = Depends(get_current_user)):
    doc = get_doc(COLLECTION, notification_id)
    if not doc:
        raise HTTPException(status_code=404, detail="Notification not found")
    if doc.get("userId") != user["uid"]:
        raise HTTPException(status_code=403, detail="Not your notification")

    updated = update_doc(
        COLLECTION,
        notification_id,
        {"readAt": datetime.now(tz=timezone.utc).isoformat()},
    )
    return {"notification": _to_response(updated).model_dump()}


@router.delete("/{notification_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_notification(notification_id: str, user: dict = Depends(get_current_user)):
    doc = get_doc(COLLECTION, notification_id)
    if not doc:
        raise HTTPException(status_code=404, detail="Notification not found")
    if doc.get("userId") != user["uid"]:
        raise HTTPException(status_code=403, detail="Not your notification")
    delete_doc(COLLECTION, notification_id)


@router.post("/send", status_code=status.HTTP_202_ACCEPTED, response_model=dict)
async def send_notification(
    payload: SendNotificationRequest,
    user: dict = Depends(require_admin),
):
    """
    Admin-only: Send a custom push notification.
    If user_ids is None → sends to all users.
    """
    now = datetime.now(tz=timezone.utc).isoformat()
    extra = {"type": payload.type}
    if payload.related_alert_id:
        extra["alertId"] = payload.related_alert_id

    if payload.user_ids:
        sent = fcm_service.send_to_users(
            payload.user_ids, payload.title, payload.body, extra
        )
        # Store notification records
        for uid in payload.user_ids:
            create_doc(
                COLLECTION,
                {
                    "userId": uid,
                    "title": payload.title,
                    "body": payload.body,
                    "type": payload.type,
                    "relatedAlertId": payload.related_alert_id,
                    "data": payload.data,
                    "isPinned": False,
                    "createdAt": now,
                },
            )
    else:
        sent = fcm_service.broadcast_to_all(payload.title, payload.body, extra)
        # Store for all users – could be very large; use a background job in production
        from app.firebase import get_db
        db = get_db()
        for doc in db.collection("users").stream():
            create_doc(
                COLLECTION,
                {
                    "userId": doc.id,
                    "title": payload.title,
                    "body": payload.body,
                    "type": payload.type,
                    "relatedAlertId": payload.related_alert_id,
                    "data": payload.data,
                    "isPinned": False,
                    "createdAt": now,
                },
            )

    return {"status": "sent", "fcm_sent_count": sent}


@router.post("/broadcast-area", status_code=status.HTTP_202_ACCEPTED, response_model=dict)
async def broadcast_to_area(
    payload: BroadcastToAreaRequest,
    user: dict = Depends(require_admin),
):
    """Admin: Send push to users within a geographic radius."""
    sent = fcm_service.send_to_area(
        title=payload.title,
        body=payload.body,
        center_lat=payload.latitude,
        center_lon=payload.longitude,
        radius_km=payload.radius_km,
        extra_data={
            "type": payload.type,
            **({"alertId": payload.related_alert_id} if payload.related_alert_id else {}),
        },
    )
    return {"status": "sent", "fcm_sent_count": sent}


@router.post("/fcm-token", response_model=dict)
async def register_fcm_token(
    payload: FCMTokenRequest,
    user: dict = Depends(get_current_user),
):
    """Store or update the caller's FCM device token."""
    from app.firebase import get_db

    db = get_db()
    db.collection("users").document(user["uid"]).update({"fcmToken": payload.token})
    return {"status": "ok", "message": "FCM token registered"}
