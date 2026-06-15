"""
Alert CRUD helpers + geo-filtering against Firestore.
"""
from typing import List, Optional
from datetime import datetime, timezone
import uuid

from app.models.alert import AlertCreate, AlertOut, AlertUpdate
from app.services.geo_service import haversine_km


def _doc_to_alert_out(doc, user_lat=None, user_lon=None) -> AlertOut:
    d = doc.to_dict()
    d["id"] = doc.id

    dist = None
    if user_lat is not None and user_lon is not None:
        dist = haversine_km(user_lat, user_lon, d["latitude"], d["longitude"])

    return AlertOut(
        id=d["id"],
        title=d["title"],
        description=d["description"],
        category=d["category"],
        severity=d["severity"],
        status=d["status"],
        timestamp=d["timestamp"],
        expiry_time=d.get("expiryTime"),
        latitude=d["latitude"],
        longitude=d["longitude"],
        radius_km=d.get("radiusKm", 5.0),
        affected_people=d.get("affectedPeople", 0),
        source_agency=d.get("sourceAgency", ""),
        tags=d.get("tags", []),
        is_verified=d.get("isVerified", False),
        image_url=d.get("imageUrl"),
        distance_km=round(dist, 2) if dist is not None else None,
    )


def get_alerts(
    db,
    *,
    latitude: Optional[float] = None,
    longitude: Optional[float] = None,
    radius_km: Optional[float] = None,
    category: Optional[str] = None,
    severity: Optional[str] = None,
    status: Optional[str] = "active",
    limit: int = 100,
) -> List[AlertOut]:
    query = db.collection("alerts")

    if status:
        query = query.where("status", "==", status)
    if category:
        query = query.where("category", "==", category)
    if severity:
        query = query.where("severity", "==", severity)

    query = query.order_by("timestamp", direction="DESCENDING").limit(limit)
    docs = query.stream()

    alerts = [_doc_to_alert_out(doc, latitude, longitude) for doc in docs]

    # Geo-filter in Python (Firestore has no native radius filter)
    if latitude is not None and longitude is not None and radius_km is not None:
        alerts = [a for a in alerts if a.distance_km is not None and a.distance_km <= radius_km]

    return alerts


def get_alert_by_id(db, alert_id: str) -> Optional[AlertOut]:
    doc = db.collection("alerts").document(alert_id).get()
    if not doc.exists:
        return None
    return _doc_to_alert_out(doc)


def create_alert(db, data: AlertCreate, created_by: str) -> AlertOut:
    alert_id = str(uuid.uuid4())
    now = datetime.now(timezone.utc).isoformat()

    payload = {
        "title":          data.title,
        "description":    data.description,
        "category":       data.category.value,
        "severity":       data.severity.value,
        "status":         "active",
        "timestamp":      now,
        "expiryTime":     data.expiry_time.isoformat() if data.expiry_time else None,
        "latitude":       data.latitude,
        "longitude":      data.longitude,
        "radiusKm":       data.radius_km,
        "affectedPeople": data.affected_people,
        "sourceAgency":   data.source_agency,
        "tags":           data.tags,
        "isVerified":     False,
        "imageUrl":       data.image_url,
        "createdBy":      created_by,
        "updatedAt":      now,
    }

    db.collection("alerts").document(alert_id).set(payload)
    doc = db.collection("alerts").document(alert_id).get()
    return _doc_to_alert_out(doc)


def update_alert(db, alert_id: str, data: AlertUpdate) -> Optional[AlertOut]:
    doc_ref = db.collection("alerts").document(alert_id)
    if not doc_ref.get().exists:
        return None

    updates = {k: v for k, v in {
        "title":          data.title,
        "description":    data.description,
        "severity":       data.severity.value if data.severity else None,
        "status":         data.status.value   if data.status   else None,
        "affectedPeople": data.affected_people,
        "expiryTime":     data.expiry_time.isoformat() if data.expiry_time else None,
        "isVerified":     data.is_verified,
        "imageUrl":       data.image_url,
        "updatedAt":      datetime.now(timezone.utc).isoformat(),
    }.items() if v is not None}

    doc_ref.update(updates)
    return _doc_to_alert_out(doc_ref.get())


def delete_alert(db, alert_id: str) -> bool:
    doc_ref = db.collection("alerts").document(alert_id)
    if not doc_ref.get().exists:
        return False
    doc_ref.delete()
    return True
