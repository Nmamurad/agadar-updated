# Agader Backend

**Python · FastAPI · Firebase (Auth + Firestore + FCM)**

Complete backend for the Agader disaster-alert & emergency-management Flutter app.

---

## Architecture

```
Flutter App
  │
  ├─ Firebase Auth ──────────► Firestore (users collection)
  │   (sign-up / sign-in)         ↑
  │                               │ Admin SDK reads role
  └─ FastAPI (this repo) ◄────────┘
       │   Bearer: Firebase ID token
       │
       ├─ /v1/alerts              Disaster alerts CRUD
       ├─ /v1/notifications       In-app notification history
       ├─ /v1/emergency-contacts  Emergency contact directory
       ├─ /v1/statistics          Admin analytics
       ├─ /v1/users               Profile management + FCM token registration
       ├─ /v1/check-in            "I am safe" check-in
       └─ /v1/health              Health-check
```

**Auth flow:**
1. Flutter uses Firebase SDK to sign-up / sign-in → gets a Firebase **ID token**.
2. Every API call includes `Authorization: Bearer <ID_TOKEN>`.
3. FastAPI verifies the token with Firebase Admin SDK (no JWT secret needed).
4. User role (`admin` / `responder` / `user`) is read from Firestore.

**Push notifications (FCM):**
- Devices register their FCM token via `POST /v1/users/me/fcm-token`.
- When an admin/responder creates an alert, FastAPI automatically broadcasts
  an FCM push to all users subscribed to that alert category.
- Admins can also manually send notifications via `POST /v1/notifications/send`.

---

## Quick Start

### 1. Firebase Setup

1. Go to **Firebase Console → Project Settings → Service Accounts**.
2. Click **"Generate new private key"** → download JSON file.
3. Save it as `firebase-service-account.json` in the project root.

Enable in Firebase console:
- **Authentication → Sign-in method → Email/Password** ✔
- **Cloud Firestore** (create in production mode) ✔
- **Cloud Messaging** ✔ (for FCM push notifications)

### 2. Flutter — register FCM token

After login, call the new endpoint so this backend can push to the device:

```dart
// In notification_service.dart, after Firebase Messaging setup:
final token = await FirebaseMessaging.instance.getToken();
if (token != null) {
  await apiService.post('/users/me/fcm-token', body: {'token': token});
}
```

### 3. Local development

```bash
# Clone / enter project
cd agader-backend

# Create virtual environment
python -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Configure
cp .env.example .env
# → edit .env: set FIREBASE_PROJECT_ID, etc.
# → place firebase-service-account.json in the project root

# Run
uvicorn app.main:app --reload --port 8000
```

Visit **http://localhost:8000/docs** for the interactive Swagger UI.

### 4. Docker

```bash
cp .env.example .env        # fill in values
# place firebase-service-account.json in project root

docker compose up --build
```

---

## API Reference

### Auth
All endpoints (except `/v1/health`) require:
```
Authorization: Bearer <Firebase-ID-Token>
```

### Endpoints

| Method | Path | Auth | Description |
|--------|------|------|-------------|
| GET | `/v1/health` | — | Health check |
| **Alerts** | | | |
| GET | `/v1/alerts` | User+ | List alerts (supports geo filter) |
| GET | `/v1/alerts/{id}` | User+ | Single alert |
| POST | `/v1/alerts` | Admin/Responder | Create alert + auto-push FCM |
| PATCH | `/v1/alerts/{id}` | Admin/Responder | Update alert |
| DELETE | `/v1/alerts/{id}` | Admin/Responder | Delete alert |
| **Notifications** | | | |
| GET | `/v1/notifications` | User+ | My notifications |
| PATCH | `/v1/notifications/{id}/read` | User+ | Mark as read |
| DELETE | `/v1/notifications/{id}` | User+ | Delete notification |
| POST | `/v1/notifications/send` | Admin | Broadcast push + in-app |
| **Emergency Contacts** | | | |
| GET | `/v1/emergency-contacts` | User+ | List contacts |
| GET | `/v1/emergency-contacts/{id}` | User+ | Single contact |
| POST | `/v1/emergency-contacts` | Admin | Add contact |
| DELETE | `/v1/emergency-contacts/{id}` | Admin | Remove contact |
| **Users** | | | |
| GET | `/v1/users/me` | User+ | My profile |
| PATCH | `/v1/users/me` | User+ | Update profile |
| POST | `/v1/users/me/fcm-token` | User+ | Register device token |
| DELETE | `/v1/users/me/fcm-token` | User+ | Remove device token (logout) |
| GET | `/v1/users` | Admin | List all users |
| **Check-In** | | | |
| POST | `/v1/check-in` | User+ | Mark myself as safe |
| GET | `/v1/check-in/history` | User+ | My check-in history |
| **Statistics** | | | |
| GET | `/v1/statistics` | Admin | Alert stats by date range |
| GET | `/v1/statistics/summary` | Admin | Dashboard counts |

### Geo filtering — alerts

```
GET /v1/alerts?latitude=35.56&longitude=45.43&radius_km=50&severity=critical
```

### Alert payload example

```json
POST /v1/alerts
{
  "title":           "Earthquake Alert",
  "description":     "Magnitude 5.2 earthquake near Sulaymaniyah",
  "category":        "earthquake",
  "severity":        "high",
  "latitude":        35.5612,
  "longitude":       45.4321,
  "radius_km":       40,
  "affected_people": 3000,
  "source_agency":   "KRDMS",
  "tags":            ["earthquake", "sulaymaniyah"],
  "expiry_time":     "2026-06-03T12:00:00Z"
}
```

---

## Firestore Collections

| Collection | Purpose |
|------------|---------|
| `users` | User profiles (written by Flutter Auth, extended by API) |
| `alerts` | Disaster alerts |
| `notifications` | In-app notification history per user |
| `emergencyContacts` | Public emergency contact directory |
| `checkIns` | User safe-status check-ins |

### `users` document fields (relevant to API)

| Field | Type | Description |
|-------|------|-------------|
| `role` | string | `user` / `admin` / `responder` |
| `fcmTokens` | array<string> | Device push tokens |
| `receiveNotifications` | bool | Opt-in to push notifications |
| `subscribedCategories` | array<string> | Alert categories to receive |

---

## Roles

| Role | Permissions |
|------|-------------|
| `user` | Read alerts, contacts, own notifications, check-in |
| `responder` | All user permissions + create/update/delete alerts |
| `admin` | All responder permissions + manage users, contacts, send broadcasts, view statistics |

Set a user's role directly in Firestore:
```
users/{uid}.role = "admin"
```

---

## Production Checklist

- [ ] Set `APP_ENV=production` in `.env`
- [ ] Use a strong random `SECRET_KEY`
- [ ] Add Firestore Security Rules (see below)
- [ ] Deploy behind HTTPS (nginx / Cloud Run / Fly.io)
- [ ] Set `allow_origins` in CORS to your actual domain

### Firestore Security Rules (minimum)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Users can read/write only their own document
    match /users/{uid} {
      allow read, write: if request.auth.uid == uid;
    }

    // Alerts are readable by anyone authenticated
    match /alerts/{alertId} {
      allow read: if request.auth != null;
      allow write: if false; // writes go through FastAPI only
    }

    // Notifications are private per-user
    match /notifications/{nid} {
      allow read, write: if request.auth.uid == resource.data.userId;
    }

    // Emergency contacts are read-only for authenticated users
    match /emergencyContacts/{cid} {
      allow read: if request.auth != null;
      allow write: if false;
    }
  }
}
```
