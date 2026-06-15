"""
Users Router
============
GET    /v1/users/me              – get own profile
PATCH  /v1/users/me              – update own profile
POST   /v1/users/check-in        – mark safe during an active alert
GET    /v1/users/check-ins       – list check-ins for an alert (admin)
GET    /v1/users                 – list all users (admin)
PATCH  /v1/users/{uid}/role      – change user role (admin)
"""

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.dependencies import get_current_user, require_admin
from app.firebase import get_db
from app.models.user import CheckInRequest, CheckInResponse, UserProfileResponse, UserProfileUpdate
from app.services.firestore_service import create_doc, list_docs, update_doc

router = APIRouter(prefix="/users", tags=["Users"])

USERS = "users"
CHECK_INS = "checkIns"

VALID_ROLES = {"admin", "user", "responder"}


# ── Profile ───────────────────────────────────────────────────────────────

@router.get("/me", response_model=dict)
async def get_my_profile(user: dict = Depends(get_current_user)):
    db = get_db()
    doc = db.collection(USERS).document(user["uid"]).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="User profile not found")
    data = doc.to_dict()
    return {
        "user": UserProfileResponse(
            uid=data.get("uid", user["uid"]),
            email=data.get("email", ""),
            display_name=data.get("displayName"),
            phone=data.get("phone"),
            photo_url=data.get("photoUrl"),
            role=data.get("role", "user"),
            created_at=data.get("createdAt", ""),
            last_login=data.get("lastLogin"),
            location=data.get("location"),
            date_of_birth=data.get("dateOfBirth"),
            latitude=data.get("latitude"),
            longitude=data.get("longitude"),
            is_verified=data.get("isVerified", False),
            receive_notifications=data.get("receiveNotifications", True),
            language=data.get("language", "en"),
            enable_location_tracking=data.get("enableLocationTracking", False),
            subscribed_categories=data.get("subscribedCategories", []),
        ).model_dump()
    }


@router.patch("/me", response_model=dict)
async def update_my_profile(
    payload: UserProfileUpdate,
    user: dict = Depends(get_current_user),
):
    updates = payload.model_dump(exclude_none=True)
    key_map = {
        "display_name": "displayName",
        "date_of_birth": "dateOfBirth",
        "receive_notifications": "receiveNotifications",
        "enable_location_tracking": "enableLocationTracking",
        "subscribed_categories": "subscribedCategories",
    }
    mapped = {key_map.get(k, k): v for k, v in updates.items()}
    mapped["lastLogin"] = datetime.now(tz=timezone.utc).isoformat()

    updated = update_doc(USERS, user["uid"], mapped)
    if not updated:
        raise HTTPException(status_code=404, detail="Profile not found")
    return {"status": "updated"}


# ── Check-in ──────────────────────────────────────────────────────────────

@router.post("/check-in", response_model=dict, status_code=status.HTTP_201_CREATED)
async def check_in_safe(
    payload: CheckInRequest,
    user: dict = Depends(get_current_user),
):
    doc = create_doc(
        CHECK_INS,
        {
            "alertId": payload.alert_id,
            "userId": user["uid"],
            "isSafe": True,
            "latitude": payload.latitude,
            "longitude": payload.longitude,
            "message": payload.message,
            "createdAt": datetime.now(tz=timezone.utc).isoformat(),
        },
    )
    return {
        "check_in": CheckInResponse(
            id=doc["id"],
            alert_id=doc["alertId"],
            user_id=doc["userId"],
            is_safe=doc["isSafe"],
            latitude=doc.get("latitude"),
            longitude=doc.get("longitude"),
            message=doc.get("message"),
            created_at=doc["createdAt"],
        ).model_dump()
    }


@router.get("/check-ins", response_model=dict)
async def list_check_ins(
    alert_id: str = Query(...),
    user: dict = Depends(require_admin),
):
    docs = list_docs(CHECK_INS, filters=[("alertId", "==", alert_id)], limit=500)
    return {
        "check_ins": [
            CheckInResponse(
                id=d["id"],
                alert_id=d["alertId"],
                user_id=d["userId"],
                is_safe=d.get("isSafe", True),
                latitude=d.get("latitude"),
                longitude=d.get("longitude"),
                message=d.get("message"),
                created_at=d.get("createdAt", ""),
            ).model_dump()
            for d in docs
        ],
        "total": len(docs),
    }


# ── Admin: list all users & change role ───────────────────────────────────

@router.get("", response_model=dict)
async def list_users(
    limit: int = Query(50, le=200),
    user: dict = Depends(require_admin),
):
    db = get_db()
    docs = list(db.collection(USERS).limit(limit).stream())
    users = []
    for d in docs:
        data = d.to_dict()
        users.append({
            "uid": data.get("uid", d.id),
            "email": data.get("email"),
            "displayName": data.get("displayName"),
            "role": data.get("role", "user"),
            "isVerified": data.get("isVerified", False),
            "createdAt": data.get("createdAt"),
        })
    return {"users": users, "total": len(users)}


@router.patch("/{uid}/role", response_model=dict)
async def change_user_role(
    uid: str,
    role: str = Query(..., description="One of: admin, user, responder"),
    admin: dict = Depends(require_admin),
):
    if role not in VALID_ROLES:
        raise HTTPException(status_code=422, detail=f"role must be one of {VALID_ROLES}")
    updated = update_doc(USERS, uid, {"role": role})
    if not updated:
        raise HTTPException(status_code=404, detail="User not found")
    return {"status": "ok", "uid": uid, "new_role": role}
