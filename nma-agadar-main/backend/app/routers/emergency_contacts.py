import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, status

from app.dependencies import get_db, get_current_user, require_admin
from app.models.emergency_contact import EmergencyContactCreate, EmergencyContactOut

router = APIRouter(prefix="/emergency-contacts", tags=["Emergency Contacts"])


def _doc_to_out(doc) -> EmergencyContactOut:
    d = doc.to_dict()
    return EmergencyContactOut(
        id=doc.id,
        name=d["name"],
        phone=d["phone"],
        email=d.get("email"),
        category=d.get("category"),
        latitude=d.get("latitude"),
        longitude=d.get("longitude"),
        address=d.get("address"),
        is_verified=d.get("isVerified", False),
        created_at=d.get("createdAt", ""),
    )


@router.get("", response_model=dict)
def list_contacts(
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    docs = db.collection("emergencyContacts").order_by("name").stream()
    contacts = [_doc_to_out(doc) for doc in docs]
    return {"contacts": [c.model_dump() for c in contacts]}


@router.get("/{contact_id}", response_model=dict)
def get_contact(
    contact_id: str,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    doc = db.collection("emergencyContacts").document(contact_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Contact not found")
    return {"contact": _doc_to_out(doc).model_dump()}


@router.post("", response_model=dict, status_code=status.HTTP_201_CREATED)
def create_contact(
    body: EmergencyContactCreate,
    db=Depends(get_db),
    current_user: dict = Depends(require_admin),
):
    cid  = str(uuid.uuid4())
    now  = datetime.now(timezone.utc).isoformat()
    data = {
        "name":        body.name,
        "phone":       body.phone,
        "email":       body.email,
        "category":    body.category,
        "latitude":    body.latitude,
        "longitude":   body.longitude,
        "address":     body.address,
        "isVerified":  True,
        "createdAt":   now,
        "createdBy":   current_user["uid"],
    }
    db.collection("emergencyContacts").document(cid).set(data)
    doc = db.collection("emergencyContacts").document(cid).get()
    return {"contact": _doc_to_out(doc).model_dump()}


@router.delete("/{contact_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_contact(
    contact_id: str,
    db=Depends(get_db),
    current_user: dict = Depends(require_admin),
):
    doc_ref = db.collection("emergencyContacts").document(contact_id)
    if not doc_ref.get().exists:
        raise HTTPException(status_code=404, detail="Contact not found")
    doc_ref.delete()
