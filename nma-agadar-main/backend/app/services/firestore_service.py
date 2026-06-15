"""
Thin helpers around Firestore to keep route code clean.
All timestamps are stored as ISO-8601 strings for JSON-friendliness.
"""

import logging
import uuid
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional

from app.firebase import get_db

logger = logging.getLogger(__name__)


def _now_iso() -> str:
    return datetime.now(tz=timezone.utc).isoformat()


def _new_id() -> str:
    return str(uuid.uuid4())


# ── Generic helpers ───────────────────────────────────────────────────────

def create_doc(collection: str, data: Dict[str, Any], doc_id: Optional[str] = None) -> Dict[str, Any]:
    db = get_db()
    doc_id = doc_id or _new_id()
    data = {**data, "id": doc_id, "createdAt": data.get("createdAt", _now_iso())}
    db.collection(collection).document(doc_id).set(data)
    return data


def get_doc(collection: str, doc_id: str) -> Optional[Dict[str, Any]]:
    db = get_db()
    doc = db.collection(collection).document(doc_id).get()
    return doc.to_dict() if doc.exists else None


def update_doc(collection: str, doc_id: str, data: Dict[str, Any]) -> Optional[Dict[str, Any]]:
    db = get_db()
    ref = db.collection(collection).document(doc_id)
    if not ref.get().exists:
        return None
    data["updatedAt"] = _now_iso()
    ref.update(data)
    return ref.get().to_dict()


def delete_doc(collection: str, doc_id: str) -> bool:
    db = get_db()
    ref = db.collection(collection).document(doc_id)
    if not ref.get().exists:
        return False
    ref.delete()
    return True


def list_docs(
    collection: str,
    filters: Optional[List[tuple]] = None,
    order_by: Optional[str] = None,
    limit: int = 50,
) -> List[Dict[str, Any]]:
    """
    filters: list of (field, op, value) tuples compatible with Firestore .where()
    """
    db = get_db()
    query = db.collection(collection)

    if filters:
        for field, op, value in filters:
            query = query.where(field, op, value)

    if order_by:
        query = query.order_by(order_by, direction="DESCENDING")

    query = query.limit(limit)
    return [doc.to_dict() for doc in query.stream()]
