"""
Firebase Admin SDK initialisation.
Called once at app startup via lifespan().
"""
import os
import firebase_admin
from firebase_admin import credentials
from app.config import settings


def initialize_firebase() -> None:
    if firebase_admin._apps:
        return  # already initialised

    sa_path = settings.firebase_service_account_path

    if os.path.exists(sa_path):
        # Prefer explicit service-account file
        cred = credentials.Certificate(sa_path)
    else:
        # Fall back to GOOGLE_APPLICATION_CREDENTIALS env var
        cred = credentials.ApplicationDefault()

    firebase_admin.initialize_app(cred)
    print("✅ Firebase Admin SDK initialised")
