"""
Emergency SOS submission — persists the SOS event and notifies admins.
"""
import uuid
from datetime import datetime, timezone
from typing import Iterable

from fastapi import APIRouter, Depends

from app.dependencies import get_db, get_current_user
from app.models.user import SosCreate
from app.services import fcm_service

router = APIRouter(prefix="/sos", tags=["SOS"])


def _normalize_phone(value: str | None) -> str:
    if not value:
        return ""
    return "".join(ch for ch in value if ch.isdigit() or ch == "+")


def _collect_family_phones(user_data: dict, fallback_contacts: Iterable[str] | None) -> list[str]:
    phones: list[str] = []

    for member in user_data.get("familyMembers", []) or []:
        if isinstance(member, dict):
            phone = _normalize_phone(member.get("phone"))
            if phone and phone not in phones:
                phones.append(phone)

    for phone in fallback_contacts or []:
        normalized = _normalize_phone(phone)
        if normalized and normalized not in phones:
            phones.append(normalized)

    return phones


def _resolve_user_ids_by_phone(db, phones: list[str], exclude_uid: str) -> list[str]:
    recipient_ids: list[str] = []
    for phone in phones:
        docs = db.collection("users").where("phone", "==", phone).stream()
        for doc in docs:
            if doc.id != exclude_uid and doc.id not in recipient_ids:
                recipient_ids.append(doc.id)
    return recipient_ids


@router.post("", response_model=dict, status_code=201)
def create_sos(
    body: SosCreate,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    uid = current_user["uid"]
    now = datetime.now(timezone.utc).isoformat()
    sos_id = str(uuid.uuid4())

    user_doc = db.collection("users").document(uid).get()
    user_data = user_doc.to_dict() if user_doc.exists else {}
    display_name = user_data.get("displayName") or current_user.get("email") or uid
    phone_number = user_data.get("phone") or current_user.get("phone_number") or ""
    family_phones = _collect_family_phones(user_data, body.contacts)
    family_ids = _resolve_user_ids_by_phone(db, family_phones, exclude_uid=uid)

    sos_record = {
        "userId": uid,
        "displayName": display_name,
        "phone": phone_number,
        "emergencyType": body.emergency_type,
        "emergencyNumber": body.emergency_number,
        "latitude": body.latitude,
        "longitude": body.longitude,
        "contacts": body.contacts or [],
        "timestamp": now,
    }
    db.collection("sos").document(sos_id).set(sos_record)

    admin_ids = [
        doc.id
        for doc in db.collection("users").where("role", "==", "admin").stream()
    ]

    recipient_ids = list(dict.fromkeys(admin_ids + family_ids))

    if recipient_ids:
        batch = db.batch()
        for recipient_id in recipient_ids:
            notification_id = str(uuid.uuid4())
            notification_ref = db.collection("notifications").document(notification_id)
            is_admin = recipient_id in admin_ids
            title = f"{body.emergency_type.title()} SOS"
            message = (
                f"{display_name} triggered SOS for {body.emergency_type} emergency. Call {body.emergency_number}."
                if is_admin
                else f"{display_name} triggered a {body.emergency_type} SOS. Open AGADER for location details."
            )
            batch.set(notification_ref, {
                "userId": recipient_id,
                "title": title,
                "body": message,
                "type": "emergency",
                "data": {
                    "sosId": sos_id,
                    "userId": uid,
                    "emergencyType": body.emergency_type,
                    "emergencyNumber": body.emergency_number,
                    "latitude": body.latitude,
                    "longitude": body.longitude,
                    "callerPhone": phone_number,
                    "recipientType": "admin" if is_admin else "family",
                },
                "createdAt": now,
                "readAt": None,
                "relatedAlertId": None,
                "isPinned": False,
            })
        batch.commit()

    devices_reached = fcm_service.send_push_notifications(
        db=db,
        title=f"{body.emergency_type.title()} SOS",
        body=f"{display_name} triggered SOS. Call {body.emergency_number}.",
        data={
            "type": "sos",
            "sosId": sos_id,
            "userId": uid,
            "emergencyType": body.emergency_type,
            "emergencyNumber": body.emergency_number,
            "latitude": str(body.latitude),
            "longitude": str(body.longitude),
            "recipientType": "admin",
        },
        target_user_ids=recipient_ids,
    )

    return {
        "success": True,
        "sos_id": sos_id,
        "admin_recipients": len(admin_ids),
        "family_recipients": len(family_ids),
        "devices_reached": devices_reached,
    }