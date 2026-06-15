"""
Check-In Safe feature — user marks themselves safe after a disaster.
"""
import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, Depends

from app.dependencies import get_db, get_current_user
from app.models.user import CheckInCreate
from app.services import fcm_service

router = APIRouter(prefix="/check-in", tags=["Check-In"])


@router.post("", response_model=dict, status_code=201)
def check_in_safe(
    body: CheckInCreate,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    """
    User marks themselves as safe.
    Optionally stores their current location and a message.
    In a real implementation you would notify the user's family contacts.
    """
    uid = current_user["uid"]
    now = datetime.now(timezone.utc).isoformat()
    cid = str(uuid.uuid4())

    record = {
        "userId":    uid,
        "latitude":  body.latitude,
        "longitude": body.longitude,
        "message":   body.message or "I am safe.",
        "timestamp": now,
    }
    db.collection("checkIns").document(cid).set(record)

    # Update the user's last known location & safe status in their profile
    update: dict = {"lastCheckIn": now, "isSafe": True}
    if body.latitude:
        update["latitude"]  = body.latitude
    if body.longitude:
        update["longitude"] = body.longitude
    db.collection("users").document(uid).update(update)

    return {"success": True, "check_in_id": cid, "timestamp": now}


@router.get("/history", response_model=dict)
def check_in_history(
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    uid  = current_user["uid"]
    docs = (
        db.collection("checkIns")
        .where("userId", "==", uid)
        .order_by("timestamp", direction="DESCENDING")
        .limit(20)
        .stream()
    )
    records = []
    for doc in docs:
        d = doc.to_dict()
        d["id"] = doc.id
        records.append(d)
    return {"check_ins": records}
