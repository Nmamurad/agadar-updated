"""
Firebase Admin SDK bootstrap.
Call `init_firebase()` once at startup; afterwards use the helper getters.
"""

import logging
from pathlib import Path

import firebase_admin
from firebase_admin import auth, credentials, firestore, messaging

from app.config import settings

logger = logging.getLogger(__name__)

_db: firestore.Client | None = None


def init_firebase() -> firebase_admin.App:
    """Initialize Firebase Admin SDK (idempotent)."""
    global _db

    if firebase_admin._apps:
        _db = firestore.client()
        return firebase_admin.get_app()

    key_path = Path(settings.FIREBASE_SERVICE_ACCOUNT_PATH)
    if not key_path.exists():
        raise FileNotFoundError(
            f"serviceAccountKey.json not found at '{key_path.resolve()}'.\n"
            "Download it from Firebase Console → Project Settings → Service Accounts → "
            "Generate New Private Key."
        )

    cred = credentials.Certificate(str(key_path))
    app = firebase_admin.initialize_app(cred)
    _db = firestore.client()
    logger.info("✅  Firebase Admin SDK initialized")
    return app


# ── convenience accessors ────────────────────────────────────────────────────

def get_db() -> firestore.Client:
    global _db
    if _db is None:
        _db = firestore.client()
    return _db


def get_auth() -> auth:        # type: ignore[valid-type]
    return auth


def get_messaging() -> messaging:  # type: ignore[valid-type]
    return messaging
