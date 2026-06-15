"""
FastAPI dependencies — auth, role guards, Firestore client.
"""
from typing import Optional
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from firebase_admin import auth as firebase_auth, firestore

bearer_scheme = HTTPBearer()


# ── Firestore singleton ────────────────────────────────────────────────────────
def get_db():
    """Return a Firestore client (reused across requests)."""
    return firestore.client()


# ── Firebase token verification ────────────────────────────────────────────────
async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
    db=Depends(get_db),
) -> dict:
    """
    Verify Firebase ID token from the Authorization header.
    Returns the decoded token dict (contains uid, email, etc.).
    """
    token = credentials.credentials
    try:
        decoded = firebase_auth.verify_id_token(token)
    except firebase_auth.ExpiredIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token has expired. Please sign in again.",
        )
    except firebase_auth.InvalidIdTokenError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid authentication token.",
        )
    except Exception as exc:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"Authentication failed: {exc}",
        )

    uid = decoded["uid"]

    # Fetch extended user profile from Firestore to get the role
    doc = db.collection("users").document(uid).get()
    role = "user"
    if doc.exists:
        role = doc.to_dict().get("role", "user")

    decoded["role"] = role
    return decoded


# ── Role guards ────────────────────────────────────────────────────────────────
def require_admin(current_user: dict = Depends(get_current_user)) -> dict:
    if current_user.get("role") != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin access required.",
        )
    return current_user


def require_admin_or_responder(
    current_user: dict = Depends(get_current_user),
) -> dict:
    if current_user.get("role") not in ("admin", "responder"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Admin or Responder access required.",
        )
    return current_user


# ── Optional auth (for public + private mixed endpoints) ──────────────────────
async def get_optional_user(
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(
        HTTPBearer(auto_error=False)
    ),
    db=Depends(get_db),
) -> Optional[dict]:
    if credentials is None:
        return None
    try:
        decoded = firebase_auth.verify_id_token(credentials.credentials)
        doc = db.collection("users").document(decoded["uid"]).get()
        decoded["role"] = doc.to_dict().get("role", "user") if doc.exists else "user"
        return decoded
    except Exception:
        return None
