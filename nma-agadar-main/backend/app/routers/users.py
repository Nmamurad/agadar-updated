"""
User profile management + FCM token registration.
"""
from fastapi import APIRouter, Depends, HTTPException

from app.dependencies import get_db, get_current_user, require_admin
from app.models.user import UserProfileUpdate, RegisterFcmTokenRequest
from firebase_admin import firestore as _fs

router = APIRouter(prefix="/users", tags=["Users"])


@router.get("/me", response_model=dict)
def get_my_profile(
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    uid = current_user["uid"]
    doc = db.collection("users").document(uid).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="User not found")
    data = doc.to_dict()
    data.pop("fcmTokens", None)          # don't expose tokens
    return {"user": data}


@router.patch("/me", response_model=dict)
def update_my_profile(
    body: UserProfileUpdate,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    uid     = current_user["uid"]
    updates = {}

    field_map = {
        "display_name":             "displayName",
        "phone":                    "phone",
        "location":                 "location",
        "language":                 "language",
        "latitude":                 "latitude",
        "longitude":                "longitude",
        "receive_notifications":    "receiveNotifications",
        "enable_location_tracking": "enableLocationTracking",
        "subscribed_categories":    "subscribedCategories",
    }
    for py_field, fs_field in field_map.items():
        val = getattr(body, py_field, None)
        if val is not None:
            updates[fs_field] = val

    if not updates:
        raise HTTPException(status_code=400, detail="No fields to update")

    db.collection("users").document(uid).update(updates)
    doc = db.collection("users").document(uid).get()
    data = doc.to_dict()
    data.pop("fcmTokens", None)
    return {"user": data}


@router.post("/me/fcm-token", response_model=dict)
def register_fcm_token(
    body: RegisterFcmTokenRequest,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    """
    Flutter calls this right after getting a new FCM token.
    Stores the token as an array element (supports multiple devices).
    """
    uid = current_user["uid"]
    db.collection("users").document(uid).update(
        {"fcmTokens": _fs.ArrayUnion([body.token])}
    )
    return {"success": True}


@router.delete("/me/fcm-token", response_model=dict)
def remove_fcm_token(
    body: RegisterFcmTokenRequest,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    """Called on logout to stop receiving notifications on this device."""
    uid = current_user["uid"]
    db.collection("users").document(uid).update(
        {"fcmTokens": _fs.ArrayRemove([body.token])}
    )
    return {"success": True}


# ── Admin: list all users ──────────────────────────────────────────────────────
@router.get("", response_model=dict)
def list_users(
    db=Depends(get_db),
    current_user: dict = Depends(require_admin),
):
    docs = db.collection("users").stream()
    users = []
    for doc in docs:
        d = doc.to_dict()
        d.pop("fcmTokens", None)
        users.append(d)
    return {"users": users}
