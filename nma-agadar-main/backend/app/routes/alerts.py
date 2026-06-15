"""
Alerts Router
=============
GET    /v1/alerts                – list (with geo + category + severity filters)
GET    /v1/alerts/{id}           – detail
POST   /v1/alerts                – create  [admin | responder]
PATCH  /v1/alerts/{id}           – update  [admin | responder]
DELETE /v1/alerts/{id}           – delete  [admin]
"""

import logging
from datetime import datetime, timedelta, timezone
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.dependencies import get_current_user, require_admin, require_admin_or_responder
from app.models.alert import AlertCreate, AlertResponse, AlertUpdate
from app.services import fcm_service
from app.services.firestore_service import (
    create_doc,
    delete_doc,
    get_doc,
    list_docs,
    update_doc,
)
from app.services.geo import is_within_radius

logger = logging.getLogger(__name__)
router = APIRouter(prefix="/alerts", tags=["Alerts"])

COLLECTION = "alerts"


# ── Helpers ───────────────────────────────────────────────────────────────

def _to_response(doc: dict) -> AlertResponse:
    return AlertResponse(
        id=doc["id"],
        title=doc["title"],
        description=doc["description"],
        category=doc["category"],
        severity=doc["severity"],
        status=doc["status"],
        timestamp=doc.get("timestamp", doc.get("createdAt", "")),
        expiry_time=doc.get("expiryTime"),
        latitude=doc["latitude"],
        longitude=doc["longitude"],
        radius_km=doc.get("radiusKm", 5.0),
        affected_people=doc.get("affectedPeople", 0),
        source_agency=doc.get("sourceAgency", ""),
        tags=doc.get("tags", []),
        is_verified=doc.get("isVerified", False),
        image_url=doc.get("imageUrl"),
        created_by=doc.get("createdBy"),
    )


# ── Routes ────────────────────────────────────────────────────────────────

@router.get("", response_model=dict)
async def list_alerts(
    latitude: Optional[float] = Query(None),
    longitude: Optional[float] = Query(None),
    radius_km: Optional[float] = Query(None, alias="radius_km"),
    category: Optional[str] = Query(None),
    severity: Optional[str] = Query(None),
    status_filter: Optional[str] = Query(None, alias="status"),
    limit: int = Query(50, le=200),
    user: dict = Depends(get_current_user),
):
    filters = []
    if category:
        filters.append(("category", "==", category))
    if severity:
        filters.append(("severity", "==", severity))
    # Default to active-only unless overridden
    alert_status = status_filter or "active"
    filters.append(("status", "==", alert_status))

    docs = list_docs(COLLECTION, filters=filters, order_by="createdAt", limit=limit)

    # Geo filter in Python (Haversine) when caller supplies coordinates
    if latitude is not None and longitude is not None and radius_km is not None:
        docs = [
            d for d in docs
            if is_within_radius(latitude, longitude, d["latitude"], d["longitude"], radius_km)
        ]

    alerts = [_to_response(d) for d in docs]
    return {"alerts": [a.model_dump() for a in alerts], "total": len(alerts)}


@router.get("/{alert_id}", response_model=dict)
async def get_alert(alert_id: str, user: dict = Depends(get_current_user)):
    doc = get_doc(COLLECTION, alert_id)
    if not doc:
        raise HTTPException(status_code=404, detail="Alert not found")
    return {"alert": _to_response(doc).model_dump()}


@router.post("", status_code=status.HTTP_201_CREATED, response_model=dict)
async def create_alert(
    payload: AlertCreate,
    user: dict = Depends(require_admin_or_responder),
):
    now = datetime.now(tz=timezone.utc)
    expiry = None
    if payload.expiry_hours:
        expiry = (now + timedelta(hours=payload.expiry_hours)).isoformat()

    data = {
        "title": payload.title,
        "description": payload.description,
        "category": payload.category.value,
        "severity": payload.severity.value,
        "status": "active",
        "timestamp": now.isoformat(),
        "expiryTime": expiry,
        "latitude": payload.latitude,
        "longitude": payload.longitude,
        "radiusKm": payload.radius_km,
        "affectedPeople": payload.affected_people,
        "sourceAgency": payload.source_agency,
        "tags": payload.tags,
        "isVerified": False,
        "imageUrl": payload.image_url,
        "createdBy": user["uid"],
        "createdAt": now.isoformat(),
    }

    doc = create_doc(COLLECTION, data)
    alert = _to_response(doc)

    # ── Push notifications via FCM ─────────────────────────────────────
    try:
        sev_emoji = {"critical": "🚨", "high": "⚠️", "medium": "🔔", "low": "ℹ️"}
        cat_emoji = {"earthquake": "🌍", "flood": "🌊", "fire": "🔥", "weather": "⛈️", "accident": "🚗", "other": "⚠️"}
        emoji = f"{sev_emoji.get(alert.severity, '⚠️')} {cat_emoji.get(alert.category, '⚠️')}"

        fcm_service.send_to_area(
            title=f"{emoji} {alert.title}",
            body=alert.description[:200],
            center_lat=alert.latitude,
            center_lon=alert.longitude,
            radius_km=alert.radius_km,
            category=alert.category,
            extra_data={"alertId": alert.id, "type": "alert", "severity": alert.severity},
        )
    except Exception as exc:
        logger.error("FCM failed after alert creation: %s", exc)
        # Don't fail the request – alert was saved successfully

    # ── Store a notification record for every relevant user ────────────
    try:
        _store_notification_for_alert(doc)
    except Exception as exc:
        logger.error("Notification record creation failed: %s", exc)

    return {"alert": alert.model_dump()}


@router.patch("/{alert_id}", response_model=dict)
async def update_alert(
    alert_id: str,
    payload: AlertUpdate,
    user: dict = Depends(require_admin_or_responder),
):
    existing = get_doc(COLLECTION, alert_id)
    if not existing:
        raise HTTPException(status_code=404, detail="Alert not found")

    updates = payload.model_dump(exclude_none=True)
    # Map Python snake_case keys → Firestore camelCase keys
    key_map = {
        "affected_people": "affectedPeople",
        "is_verified": "isVerified",
        "radius_km": "radiusKm",
    }
    mapped = {key_map.get(k, k): v for k, v in updates.items()}
    # For enums, use their .value
    for k, v in mapped.items():
        if hasattr(v, "value"):
            mapped[k] = v.value

    doc = update_doc(COLLECTION, alert_id, mapped)
    if not doc:
        raise HTTPException(status_code=404, detail="Alert not found after update")
    return {"alert": _to_response(doc).model_dump()}


@router.delete("/{alert_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_alert(alert_id: str, user: dict = Depends(require_admin)):
    if not delete_doc(COLLECTION, alert_id):
        raise HTTPException(status_code=404, detail="Alert not found")


# ── Internal helper ───────────────────────────────────────────────────────

def _store_notification_for_alert(alert_doc: dict):
    """Create a Notification record so the in-app notification list is populated."""
    from app.firebase import get_db
    from app.services.firestore_service import create_doc as _create
    import uuid

    db = get_db()
    # Grab every user – in production you'd filter by subscribed categories & location
    users = db.collection("users").where("receiveNotifications", "==", True).stream()
    for u in users:
        _create(
            "notifications",
            {
                "userId": u.id,
                "title": alert_doc["title"],
                "body": alert_doc["description"][:300],
                "type": "alert",
                "relatedAlertId": alert_doc["id"],
                "isPinned": alert_doc.get("severity") == "critical",
                "data": {
                    "category": alert_doc.get("category"),
                    "severity": alert_doc.get("severity"),
                },
                "createdAt": datetime.now(tz=timezone.utc).isoformat(),
            },
        )
