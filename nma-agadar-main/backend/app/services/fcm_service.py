"""
Firebase Cloud Messaging (FCM) push-notification service.

Uses the Firebase Admin SDK — no separate FCM key is needed
once the Admin SDK is initialised with a service-account credential.
"""
import logging
from typing import List, Optional, Dict, Any

from firebase_admin import messaging, firestore

logger = logging.getLogger(__name__)


def _get_user_fcm_tokens(db, user_ids: Optional[List[str]] = None) -> Dict[str, List[str]]:
    """
    Returns {uid: [fcm_token, ...]} for the requested users.
    If user_ids is None, fetch all users that have receiveNotifications=True.
    """
    result: Dict[str, List[str]] = {}

    if user_ids:
        for uid in user_ids:
            doc = db.collection("users").document(uid).get()
            if doc.exists:
                data = doc.to_dict()
                tokens = data.get("fcmTokens", [])
                if tokens:
                    result[uid] = tokens if isinstance(tokens, list) else [tokens]
    else:
        query = db.collection("users").where("receiveNotifications", "==", True).stream()
        for doc in query:
            data = doc.to_dict()
            tokens = data.get("fcmTokens", [])
            if tokens:
                result[doc.id] = tokens if isinstance(tokens, list) else [tokens]

    return result


def send_push_notifications(
    *,
    db,
    title: str,
    body: str,
    data: Optional[Dict[str, str]] = None,
    target_user_ids: Optional[List[str]] = None,
    category: Optional[str] = None,
) -> int:
    """
    Send FCM push notifications.

    - target_user_ids=None  → broadcast to all users who enabled notifications
    - target_user_ids=[uid] → send only to those users
    - category              → further filter to users subscribed to that category

    Returns the number of devices reached.
    """
    # Fetch tokens
    uid_tokens = _get_user_fcm_tokens(db, target_user_ids)

    # Filter by subscribed category if provided
    if category and target_user_ids is None:
        filtered: Dict[str, List[str]] = {}
        query = (
            db.collection("users")
            .where("receiveNotifications", "==", True)
            .where("subscribedCategories", "array_contains", category)
            .stream()
        )
        subscribed_uids = {doc.id for doc in query}
        for uid, tokens in uid_tokens.items():
            if uid in subscribed_uids:
                filtered[uid] = tokens
        uid_tokens = filtered

    all_tokens = [tok for tokens in uid_tokens.values() for tok in tokens]
    if not all_tokens:
        logger.info("FCM: no device tokens found — notification not sent")
        return 0

    # Build FCM message(s)
    # MulticastMessage supports up to 500 tokens per call
    CHUNK = 500
    total_sent = 0

    for i in range(0, len(all_tokens), CHUNK):
        chunk = all_tokens[i : i + CHUNK]
        message = messaging.MulticastMessage(
            notification=messaging.Notification(title=title, body=body),
            data={k: str(v) for k, v in (data or {}).items()},
            android=messaging.AndroidConfig(
                priority="high",
                notification=messaging.AndroidNotification(
                    channel_id="alerts_channel",
                    sound="default",
                    default_vibrate_timings=True,
                ),
            ),
            apns=messaging.APNSConfig(
                payload=messaging.APNSPayload(
                    aps=messaging.Aps(sound="default", badge=1)
                )
            ),
            tokens=chunk,
        )
        try:
            response = messaging.send_each_for_multicast(message)
            total_sent += response.success_count
            if response.failure_count > 0:
                logger.warning(
                    "FCM: %d failures out of %d",
                    response.failure_count,
                    len(chunk),
                )
                # Clean up invalid tokens
                _cleanup_invalid_tokens(db, uid_tokens, chunk, response.responses)
        except Exception as exc:
            logger.error("FCM send error: %s", exc)

    logger.info("FCM: sent to %d devices", total_sent)
    return total_sent


def _cleanup_invalid_tokens(db, uid_tokens: Dict[str, List[str]], chunk: List[str], responses):
    """Remove stale FCM tokens from Firestore."""
    invalid_tokens = set()
    for idx, resp in enumerate(responses):
        if not resp.success:
            error_code = getattr(resp.exception, "code", "")
            if error_code in (
                "registration-token-not-registered",
                "invalid-registration-token",
            ):
                invalid_tokens.add(chunk[idx])

    if not invalid_tokens:
        return

    for uid, tokens in uid_tokens.items():
        cleaned = [t for t in tokens if t not in invalid_tokens]
        if len(cleaned) != len(tokens):
            db.collection("users").document(uid).update(
                {"fcmTokens": cleaned}
            )
