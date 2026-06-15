from typing import Optional
from fastapi import APIRouter, Depends, HTTPException, status, Query

from app.dependencies import get_db, get_current_user, require_admin_or_responder, require_admin
from app.models.alert import AlertCreate, AlertOut, AlertUpdate
from app.services import alert_service, fcm_service

router = APIRouter(prefix="/alerts", tags=["Alerts"])


# ── camelCase for Flutter ──────────────────────────────────────────────────────
def _to_camel(a: dict) -> dict:
    return {
        "id":             a["id"],
        "title":          a["title"],
        "description":    a["description"],
        "category":       a["category"],
        "severity":       a["severity"],
        "status":         a["status"],
        "timestamp":      a["timestamp"],
        "expiryTime":     a.get("expiry_time"),
        "latitude":       a["latitude"],
        "longitude":      a["longitude"],
        "radiusKm":       a.get("radius_km", 5.0),
        "affectedPeople": a.get("affected_people", 0),
        "sourceAgency":   a.get("source_agency", ""),
        "tags":           a.get("tags", []),
        "isVerified":     a.get("is_verified", False),
        "imageUrl":       a.get("image_url"),
    }


# ── Routes ─────────────────────────────────────────────────────────────────────

@router.get("", response_model=dict)
def list_alerts(
    latitude:     Optional[float] = Query(None),
    longitude:    Optional[float] = Query(None),
    radius_km:    Optional[float] = Query(None, alias="radius_km"),
    category:     Optional[str]   = Query(None),
    severity:     Optional[str]   = Query(None),
    alert_status: Optional[str]   = Query("active", alias="status"),
    limit:        int             = Query(100, le=500),
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    alerts = alert_service.get_alerts(
        db,
        latitude=latitude,
        longitude=longitude,
        radius_km=radius_km,
        category=category,
        severity=severity,
        status=alert_status,
        limit=limit,
    )
    return {"alerts": [_to_camel(a.model_dump()) for a in alerts]}


@router.get("/{alert_id}", response_model=dict)
def get_alert(
    alert_id: str,
    db=Depends(get_db),
    current_user: dict = Depends(get_current_user),
):
    alert = alert_service.get_alert_by_id(db, alert_id)
    if not alert:
        raise HTTPException(status_code=404, detail="Alert not found")
    return {"alert": _to_camel(alert.model_dump())}


@router.post("", response_model=dict, status_code=status.HTTP_201_CREATED)
def create_alert(
    body: AlertCreate,
    db=Depends(get_db),
    current_user: dict = Depends(require_admin_or_responder),
):
    alert = alert_service.create_alert(db, body, created_by=current_user["uid"])

    # Push notification to all users subscribed to this category
    fcm_service.send_push_notifications(
        db=db,
        title=f"🚨 {alert.title}",
        body=alert.description[:120],
        data={"alertId": alert.id, "category": alert.category, "severity": alert.severity},
        category=alert.category,
    )

    return {"alert": _to_camel(alert.model_dump())}


@router.patch("/{alert_id}", response_model=dict)
def update_alert(
    alert_id: str,
    body: AlertUpdate,
    db=Depends(get_db),
    current_user: dict = Depends(require_admin_or_responder),
):
    alert = alert_service.update_alert(db, alert_id, body)
    if not alert:
        raise HTTPException(status_code=404, detail="Alert not found")
    return {"alert": _to_camel(alert.model_dump())}


@router.delete("/{alert_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_alert(
    alert_id: str,
    db=Depends(get_db),
    current_user: dict = Depends(require_admin_or_responder),
):
    deleted = alert_service.delete_alert(db, alert_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Alert not found")