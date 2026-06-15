"""
In-app notification history + admin push-send endpoint.
"""
import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, status

from app.dependencies import get_db, get_current_user, require_admin
from app.models.notification import NotificationOut, SendNotificationRequest
from app.services import fcm_service

router = APIRouter(prefix="/notifications", tags=["Notifications"])


def _doc_to_out(doc) -> NotificationOut:
    d = doc.to_dict()
    return NotificationOut(
        id=doc.id,
        user_id=d.get("userId", ""),
        title=d.get("title", ""),
        body=d.get("body", ""),
        type=d.get("type", "alert"),
        data=d.get("data"),
        created_at=d.get("createdAt", ""),
        read_at=d.get("readAt"),
        related_alert_id=d.get("relatedAlertId"),
        is_pinned=d.get("isPinned", False),
    )


@router.get("", response_model=dict)
def list_notifications(
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    uid = current_user["uid"]
    docs = (
        db.collection("notifications")
        .where("userId", "==", uid)
        .order_by("createdAt", direction="DESCENDING")
        .limit(100)
        .stream()
    )
    notifications = [_doc_to_out(doc) for doc in docs]
    return {"notifications": [n.model_dump() for n in notifications]}


@router.patch("/{notification_id}/read", response_model=dict)
def mark_as_read(
    notification_id: str,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    doc_ref = db.collection("notifications").document(notification_id)
    doc = doc_ref.get()

    if not doc.exists:
        raise HTTPException(status_code=404, detail="Notification not found")
    if doc.to_dict().get("userId") != current_user["uid"]:
        raise HTTPException(status_code=403, detail="Not your notification")

    doc_ref.update({"readAt": datetime.now(timezone.utc).isoformat()})
    return {"success": True}


@router.post("/send", status_code=status.HTTP_201_CREATED)
def send_notification(
    body: SendNotificationRequest,
    db=Depends(get_db),
    current_user: dict = Depends(require_admin),
):
    """
    Admin endpoint — creates in-app notification records AND
    sends FCM push notifications.
    """
    now = datetime.now(timezone.utc).isoformat()

    # Resolve target users
    if body.target_user_ids:
        uids = body.target_user_ids
    else:
        uids = [doc.id for doc in db.collection("users").stream()]

    # Persist in-app notification for each user
    batch = db.batch()
    for uid in uids:
        nid = str(uuid.uuid4())
        ref = db.collection("notifications").document(nid)
        batch.set(ref, {
            "userId":         uid,
            "title":          body.title,
            "body":           body.body,
            "type":           body.type,
            "data":           body.data or {},
            "createdAt":      now,
            "readAt":         None,
            "relatedAlertId": body.related_alert_id,
            "isPinned":       False,
        })
    batch.commit()

    # Push via FCM
    sent = fcm_service.send_push_notifications(
        db=db,
        title=body.title,
        body=body.body,
        data=body.data,
        target_user_ids=body.target_user_ids,
    )

    return {
        "success":       True,
        "recipients":    len(uids),
        "devices_reached": sent,
    }


@router.delete("/{notification_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_notification(
    notification_id: str,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    doc_ref = db.collection("notifications").document(notification_id)
    doc = doc_ref.get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Not found")
    if doc.to_dict().get("userId") != current_user["uid"]:
        raise HTTPException(status_code=403, detail="Not your notification")
    doc_ref.delete()
