"""
Emergency Contacts Router
=========================
GET    /v1/emergency-contacts           – list all
GET    /v1/emergency-contacts/{id}      – detail
POST   /v1/emergency-contacts           – create  [admin]
PATCH  /v1/emergency-contacts/{id}      – update  [admin]
DELETE /v1/emergency-contacts/{id}      – delete  [admin]
"""

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status

from app.dependencies import get_current_user, require_admin
from app.models.emergency_contact import (
    EmergencyContactCreate,
    EmergencyContactResponse,
    EmergencyContactUpdate,
)
from app.services.firestore_service import (
    create_doc,
    delete_doc,
    get_doc,
    list_docs,
    update_doc,
)

router = APIRouter(prefix="/emergency-contacts", tags=["Emergency Contacts"])
COLLECTION = "emergencyContacts"


def _to_response(doc: dict) -> EmergencyContactResponse:
    return EmergencyContactResponse(
        id=doc["id"],
        name=doc["name"],
        phone=doc["phone"],
        email=doc.get("email"),
        category=doc.get("category"),
        latitude=doc.get("latitude"),
        longitude=doc.get("longitude"),
        address=doc.get("address"),
        is_verified=doc.get("isVerified", False),
        created_at=doc.get("createdAt", ""),
    )


@router.get("", response_model=dict)
async def list_contacts(user: dict = Depends(get_current_user)):
    docs = list_docs(COLLECTION, order_by="createdAt", limit=200)
    return {"contacts": [_to_response(d).model_dump() for d in docs]}


@router.get("/{contact_id}", response_model=dict)
async def get_contact(contact_id: str, user: dict = Depends(get_current_user)):
    doc = get_doc(COLLECTION, contact_id)
    if not doc:
        raise HTTPException(status_code=404, detail="Contact not found")
    return {"contact": _to_response(doc).model_dump()}


@router.post("", status_code=status.HTTP_201_CREATED, response_model=dict)
async def create_contact(
    payload: EmergencyContactCreate,
    user: dict = Depends(require_admin),
):
    data = {
        **payload.model_dump(),
        "isVerified": True,
        "createdBy": user["uid"],
        "createdAt": datetime.now(tz=timezone.utc).isoformat(),
    }
    # Rename snake_case keys to camelCase for consistency
    key_map = {
        "phone": "phone",
        "email": "email",
        "category": "category",
        "latitude": "latitude",
        "longitude": "longitude",
        "address": "address",
    }
    doc = create_doc(COLLECTION, data)
    return {"contact": _to_response(doc).model_dump()}


@router.patch("/{contact_id}", response_model=dict)
async def update_contact(
    contact_id: str,
    payload: EmergencyContactUpdate,
    user: dict = Depends(require_admin),
):
    existing = get_doc(COLLECTION, contact_id)
    if not existing:
        raise HTTPException(status_code=404, detail="Contact not found")

    updates = payload.model_dump(exclude_none=True)
    key_map = {"is_verified": "isVerified"}
    mapped = {key_map.get(k, k): v for k, v in updates.items()}

    doc = update_doc(COLLECTION, contact_id, mapped)
    return {"contact": _to_response(doc).model_dump()}


@router.delete("/{contact_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_contact(contact_id: str, user: dict = Depends(require_admin)):
    if not delete_doc(COLLECTION, contact_id):
        raise HTTPException(status_code=404, detail="Contact not found")
