<div align="center">

# 🚨 AGADER

### Emergency Alert & Disaster Management System

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Python](https://img.shields.io/badge/Python-3.11+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://python.org)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.115-009688?style=for-the-badge&logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Firebase](https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black)](https://firebase.google.com)

**Real-time disaster alert and emergency management mobile application**  
_Earthquake · Flood · Fire · Weather · Accident alerts with instant push notifications_

</div>

---

## 📱 Screenshots

> Coming soon — add your app screenshots here

---

## ✨ Features

- 🚨 **Real-time disaster alerts** — earthquake, flood, fire, weather, accident
- 📍 **Geo-filtering** — only see alerts near your location
- 🔔 **Push notifications** — instant FCM alerts to all subscribed users
- 👤 **Role-based access** — Admin, Responder, User
- ✅ **Check-In Safe** — mark yourself safe after a disaster
- 📞 **Emergency contacts** — verified directory of emergency services
- 📊 **Admin dashboard** — statistics and system management
- 🌐 **Multi-language** — English, Arabic, Kurdish (Sorani)
- 🔒 **Firebase Auth** — secure email/password authentication

---

## 🏗️ Architecture

```
Flutter App (Android / iOS)
    │
    ├── Firebase Auth ──────────► Firestore (users collection)
    │   (sign-up / sign-in)            │
    │                                  │ Admin SDK reads role
    └── FastAPI Backend ◄──────────────┘
         Authorization: Bearer <Firebase-ID-Token>
         │
         ├── /v1/alerts              Disaster alerts CRUD + auto FCM push
         ├── /v1/notifications       In-app notification history
         ├── /v1/emergency-contacts  Emergency directory
         ├── /v1/statistics          Admin analytics
         ├── /v1/users               Profile + FCM token management
         ├── /v1/check-in            Safe check-in
         └── /v1/health              Health check
```

---

## 🛠️ Tech Stack

| Layer                 | Technology                     |
| --------------------- | ------------------------------ |
| 📱 Mobile App         | Flutter (Dart)                 |
| ⚙️ Backend            | Python + FastAPI               |
| 🔐 Authentication     | Firebase Auth                  |
| 🗄️ Database           | Cloud Firestore                |
| 📲 Push Notifications | Firebase Cloud Messaging (FCM) |
| 🚀 Server             | Uvicorn + Docker               |

---

## 📁 Project Structure

```
agader-app/
├── lib/                          # Flutter app
│   ├── main.dart
│   ├── firebase_options.dart
│   ├── config/
│   │   └── app_theme.dart
│   ├── models/
│   │   ├── user_model.dart
│   │   ├── alert_model.dart
│   │   ├── notification_model.dart
│   │   └── emergency_contact_model.dart
│   ├── services/
│   │   ├── api_service.dart       ← All HTTP calls to backend
│   │   ├── auth_service.dart      ← Firebase Auth
│   │   ├── notification_service.dart
│   │   └── location_service.dart
│   ├── providers/
│   │   ├── user_provider.dart
│   │   ├── alert_provider.dart
│   │   └── notification_provider.dart
│   └── screens/
│       ├── home_screen.dart
│       ├── alerts_browse_screen.dart
│       ├── notifications_screen.dart
│       ├── emergency_contacts_screen.dart
│       ├── check_in_safe_screen.dart
│       ├── admin_panel_screen.dart
│       └── profile_screen.dart
│
└── backend/                       # Python FastAPI backend
    ├── app/
    │   ├── main.py
    │   ├── config.py
    │   ├── dependencies.py        ← Token verification + role guards
    │   ├── firebase_admin_setup.py
    │   ├── models/
    │   ├── routers/
    │   └── services/
    │       ├── alert_service.py
    │       ├── fcm_service.py     ← FCM push notifications
    │       └── geo_service.py     ← Haversine distance
    ├── requirements.txt
    ├── Dockerfile
    ├── docker-compose.yml
    └── .env.example
```

---

## 🚀 Quick Start

### Prerequisites

- Flutter SDK 3.x
- Python 3.11+
- Firebase account
- Node.js (for FlutterFire CLI)

---

### 1️⃣ Firebase Setup

1. Go to [console.firebase.google.com](https://console.firebase.google.com) → Create a project
2. Enable **Authentication** → Email/Password
3. Create **Firestore Database** → Start in test mode
4. Enable **Cloud Messaging** (FCM)
5. Create **Firestore Indexes**:
   - `alerts` collection: `status` ASC + `timestamp` DESC
   - `notifications` collection: `userId` ASC + `createdAt` DESC
6. Go to **Project Settings → Service Accounts** → Generate new private key
7. Rename the downloaded file to `firebase-service-account.json`
8. Place it in `agader-app/backend/`

---

### 2️⃣ Backend Setup

```bash
# Go to backend folder
cd agader-app/backend

# Create virtual environment
python3 -m venv .venv

# Activate it
source .venv/bin/activate        # Mac/Linux
.venv\Scripts\activate           # Windows

# Install dependencies
pip install -r requirements.txt

# Configure environment
cp .env.example .env
# Edit .env and set your FIREBASE_PROJECT_ID

# Start the server
uvicorn app.main:app --reload --port 8000 --host 0.0.0.0
```

✅ Server running at `http://localhost:8000`  
📖 API docs at `http://localhost:8000/docs`

---

### 3️⃣ Flutter Setup

```bash
# Install FlutterFire CLI
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli

# Connect Flutter to Firebase
cd agader-app
flutterfire configure

# Set your backend URL in lib/services/api_service.dart
# static const String _baseUrl = 'http://YOUR_WIFI_IP:8000/v1';

# Install packages and run
flutter pub get
flutter run
```

> **Note:** Add `android:usesCleartextTraffic="true"` to your `AndroidManifest.xml` for local development.

---

### 4️⃣ Run with Docker

```bash
cd agader-app/backend
cp .env.example .env       # fill in values
docker compose up --build
```

---

## 📡 API Reference

All endpoints require: `Authorization: Bearer <Firebase-ID-Token>`

### Alerts

| Method   | Endpoint          | Role            | Description                                    |
| -------- | ----------------- | --------------- | ---------------------------------------------- |
| `GET`    | `/v1/alerts`      | All             | List alerts with geo/category/severity filters |
| `GET`    | `/v1/alerts/{id}` | All             | Get single alert                               |
| `POST`   | `/v1/alerts`      | Admin/Responder | Create alert + auto FCM push                   |
| `PATCH`  | `/v1/alerts/{id}` | Admin/Responder | Update alert                                   |
| `DELETE` | `/v1/alerts/{id}` | Admin/Responder | Delete alert                                   |

### Notifications

| Method  | Endpoint                      | Role  | Description                     |
| ------- | ----------------------------- | ----- | ------------------------------- |
| `GET`   | `/v1/notifications`           | All   | My notification history         |
| `PATCH` | `/v1/notifications/{id}/read` | All   | Mark as read                    |
| `POST`  | `/v1/notifications/send`      | Admin | Broadcast to all/specific users |

### Users & More

| Method  | Endpoint                 | Role   | Description              |
| ------- | ------------------------ | ------ | ------------------------ |
| `GET`   | `/v1/users/me`           | All    | My profile               |
| `PATCH` | `/v1/users/me`           | All    | Update profile           |
| `POST`  | `/v1/users/me/fcm-token` | All    | Register device for push |
| `GET`   | `/v1/emergency-contacts` | All    | Emergency directory      |
| `POST`  | `/v1/check-in`           | All    | Mark myself as safe      |
| `GET`   | `/v1/statistics`         | Admin  | Alert statistics         |
| `GET`   | `/v1/health`             | Public | Health check             |

### Example — Create Alert

```json
POST /v1/alerts
{
  "title": "Earthquake Alert",
  "description": "Magnitude 5.2 near Sulaymaniyah",
  "category": "earthquake",
  "severity": "high",
  "latitude": 35.5612,
  "longitude": 45.4321,
  "radius_km": 50,
  "affected_people": 3000,
  "source_agency": "KRDMS",
  "tags": ["earthquake", "sulaymaniyah"]
}
```

### Example — Geo Filter

```
GET /v1/alerts?latitude=35.56&longitude=45.43&radius_km=50&severity=critical
```

---

## 👥 User Roles

| Role        | Permissions                                                         |
| ----------- | ------------------------------------------------------------------- |
| `user`      | Read alerts, view contacts, manage own notifications, check-in safe |
| `responder` | All user permissions + create, update, delete alerts                |
| `admin`     | Everything + manage users, send broadcasts, view statistics         |

> Set role in Firestore: `users/{uid}` → edit `role` field → `admin` / `responder` / `user`

---

## 🗄️ Firestore Collections

| Collection          | Description                                      |
| ------------------- | ------------------------------------------------ |
| `users`             | User profiles with role, FCM tokens, preferences |
| `alerts`            | Disaster alerts                                  |
| `notifications`     | In-app notification history per user             |
| `emergencyContacts` | Emergency phone directory                        |
| `checkIns`          | User safe check-in records                       |

---

## 🔒 Environment Variables

```env
FIREBASE_SERVICE_ACCOUNT_PATH=firebase-service-account.json
FIREBASE_PROJECT_ID=your-project-id
APP_ENV=development
SECRET_KEY=change-me-in-production
```

> ⚠️ Never commit `.env` or `firebase-service-account.json` to Git!

---

## 🧪 Testing

```bash
# Run the test script
cd backend
python test.py
```

Expected output:

```
✅ Got token!
Alerts: 200 {'alerts': [...]}
Notifications: 200 {'notifications': [...]}
Create Alert: 201 {'alert': {...}}
```

---

## 🐛 Troubleshooting

| Error                          | Solution                                                                  |
| ------------------------------ | ------------------------------------------------------------------------- |
| `403 Forbidden`                | Flutter not sending token — check `await _headers` in api_service.dart    |
| `500 Internal Server Error`    | Missing Firestore index — create indexes in Firestore → Indexes tab       |
| `ERR_CONNECTION_REFUSED`       | Backend not running — start with `--host 0.0.0.0`                         |
| Firebase Admin not initialised | `firebase-service-account.json` missing or wrong path                     |
| Mock data showing              | Exception caught silently — check Flutter debug console                   |
| FCM push not received          | FCM token not registered — call `POST /v1/users/me/fcm-token` after login |

---

## 📋 Alert Categories & Severities

**Categories:** `earthquake` · `flood` · `fire` · `weather` · `accident` · `other`

**Severities:** `critical` · `high` · `medium` · `low`

---

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch: `git checkout -b feature/my-feature`
3. Commit your changes: `git commit -m 'Add my feature'`
4. Push to the branch: `git push origin feature/my-feature`
5. Open a Pull Request

---

## 📄 License

This project is licensed under the MIT License.

---

<div align="center">

**Built with ❤️ for emergency response and disaster management**

[Report Bug](https://github.com/Thexz3n/nma-agadar/issues) · [Request Feature](https://github.com/Thexz3n/nma-agadar/issues)

</div>
