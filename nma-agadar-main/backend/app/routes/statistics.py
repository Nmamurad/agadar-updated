"""
Statistics Router
=================
GET /v1/statistics   – aggregate counts for the admin dashboard
"""

from collections import defaultdict
from datetime import datetime, timezone
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.dependencies import require_admin_or_responder
from app.firebase import get_db

router = APIRouter(prefix="/statistics", tags=["Statistics"])


@router.get("", response_model=dict)
async def get_statistics(
    start_date: Optional[str] = Query(None),
    end_date: Optional[str] = Query(None),
    user: dict = Depends(require_admin_or_responder),
):
    """
    Returns alert and user counts broken down by:
      - category
      - severity
      - status
      - date (day-by-day counts within the range)
    Also returns total users and active check-ins.
    """
    db = get_db()

    # ── Parse date range ──────────────────────────────────────────────
    try:
        start = datetime.fromisoformat(start_date) if start_date else None
        end = datetime.fromisoformat(end_date) if end_date else None
    except ValueError:
        start = end = None

    # ── Pull alerts ───────────────────────────────────────────────────
    query = db.collection("alerts")
    alerts = [doc.to_dict() for doc in query.stream()]

    # Filter by date range
    if start or end:
        def in_range(a: dict) -> bool:
            try:
                ts = datetime.fromisoformat(a.get("timestamp") or a.get("createdAt", ""))
                if ts.tzinfo is None:
                    ts = ts.replace(tzinfo=timezone.utc)
                if start and ts < start.replace(tzinfo=timezone.utc) if start.tzinfo is None else start:
                    return False
                if end and ts > end.replace(tzinfo=timezone.utc) if end.tzinfo is None else end:
                    return False
                return True
            except Exception:
                return True
        alerts = [a for a in alerts if in_range(a)]

    # ── Aggregate ─────────────────────────────────────────────────────
    by_category: dict[str, int] = defaultdict(int)
    by_severity: dict[str, int] = defaultdict(int)
    by_status: dict[str, int] = defaultdict(int)
    by_date: dict[str, int] = defaultdict(int)

    for a in alerts:
        by_category[a.get("category", "other")] += 1
        by_severity[a.get("severity", "medium")] += 1
        by_status[a.get("status", "active")] += 1

        ts_str = a.get("timestamp") or a.get("createdAt", "")
        try:
            day = datetime.fromisoformat(ts_str).strftime("%Y-%m-%d")
            by_date[day] += 1
        except Exception:
            pass

    # ── Users ─────────────────────────────────────────────────────────
    all_users = list(db.collection("users").stream())
    total_users = len(all_users)
    verified_users = sum(1 for u in all_users if u.to_dict().get("isVerified", False))

    # ── Check-ins ─────────────────────────────────────────────────────
    check_ins = list(db.collection("checkIns").where("isSafe", "==", True).stream())
    total_check_ins = len(check_ins)

    return {
        "total_alerts": len(alerts),
        "by_category": dict(by_category),
        "by_severity": dict(by_severity),
        "by_status": dict(by_status),
        "by_date": dict(sorted(by_date.items())),
        "total_users": total_users,
        "verified_users": verified_users,
        "total_safe_check_ins": total_check_ins,
    }
