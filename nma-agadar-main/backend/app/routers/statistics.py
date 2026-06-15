"""
Alert statistics for admin panel.
"""
from collections import Counter
from datetime import datetime
from fastapi import APIRouter, Depends, Query

from app.dependencies import get_db, get_current_user, require_admin

router = APIRouter(prefix="/statistics", tags=["Statistics"])


@router.get("", response_model=dict)
def get_statistics(
    start_date: str = Query(..., description="ISO datetime"),
    end_date:   str = Query(..., description="ISO datetime"),
    db=Depends(get_db),
    current_user: dict = Depends(require_admin),
):
    start = datetime.fromisoformat(start_date)
    end   = datetime.fromisoformat(end_date)

    docs = (
        db.collection("alerts")
        .where("timestamp", ">=", start.isoformat())
        .where("timestamp", "<=", end.isoformat())
        .stream()
    )

    alerts = [doc.to_dict() for doc in docs]

    category_counts  = Counter(a.get("category",  "other")  for a in alerts)
    severity_counts  = Counter(a.get("severity",  "medium") for a in alerts)
    status_counts    = Counter(a.get("status",    "active")  for a in alerts)

    total_affected   = sum(a.get("affectedPeople", 0) for a in alerts)
    verified_count   = sum(1 for a in alerts if a.get("isVerified"))

    return {
        "period":          {"start": start_date, "end": end_date},
        "total_alerts":    len(alerts),
        "total_affected":  total_affected,
        "verified_alerts": verified_count,
        "by_category":     dict(category_counts),
        "by_severity":     dict(severity_counts),
        "by_status":       dict(status_counts),
    }


@router.get("/summary", response_model=dict)
def get_summary(
    db=Depends(get_db),
    current_user: dict = Depends(require_admin),
):
    """Quick dashboard summary — total users, active alerts, unread notifications."""
    total_users = len(list(db.collection("users").stream()))

    active_alerts = len(
        list(db.collection("alerts").where("status", "==", "active").stream())
    )

    unread_notifications = len(
        list(
            db.collection("notifications")
            .where("readAt", "==", None)
            .stream()
        )
    )

    return {
        "total_users":           total_users,
        "active_alerts":         active_alerts,
        "unread_notifications":  unread_notifications,
    }
