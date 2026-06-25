from pydantic_settings import BaseSettings, SettingsConfigDict
from functools import lru_cache


class Settings(BaseSettings):
    # ── Firebase ──────────────────────────────────────────────────────────────
    # Path to your Firebase service account JSON file, OR
    # set GOOGLE_APPLICATION_CREDENTIALS env var to the path.
    firebase_service_account_path: str = "firebase-service-account.json"
    firebase_project_id: str = ""

    # ── App ────────────────────────────────────────────────────────────────────
    app_env: str = "development"          # development | production
    secret_key: str = "change-me-in-production"
    api_v1_prefix: str = "/v1"

    # ── FCM ────────────────────────────────────────────────────────────────────
    # FCM is handled via Firebase Admin SDK — no extra key needed.

    # ── External data feeds (Kurdistan live overview) ───────────────────────────
    # Free key from https://firms.modaps.eosdis.nasa.gov/api/map_key/
    # Leave blank and the fires layer will simply return an empty list.
    nasa_firms_map_key: str = ""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
