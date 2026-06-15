import requests
import json

# ── Step 1: Get Firebase token ─────────────────────────────
# Replace these with your real email and password
EMAIL    = "muslimmahmmodit@gmail.com"
PASSWORD = "12344321"
API_KEY  = "AIzaSyBjw966jEMBoKJWag19akoI88jbmIJHxbs"   # see below how to get this

url = f"https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={API_KEY}"
res = requests.post(url, json={"email": EMAIL, "password": PASSWORD, "returnSecureToken": True})
token = res.json().get("idToken")
print("✅ Got token!" if token else "❌ Failed: " + str(res.json()))


#inser

# ── Step 2: Test the API ───────────────────────────────────
headers = {"Authorization": f"Bearer {token}"}

# r = requests.get("http://localhost:8000/v1/alerts?radius_km=50", headers=headers)
# print("Alerts:", r.status_code, r.json())

# r = requests.get("http://localhost:8000/v1/notifications", headers=headers)
# print("Notifications:", r.status_code, r.json())


# # ── Step 3: Create a test alert ────────────────────────────
# alert_data = {
#     "title": "Test Earthquake Alert",
#     "description": "This is a test alert from the backend",
#     "category": "earthquake",
#     "severity": "high",
#     "latitude": 35.5612,
#     "longitude": 45.4321,
#     "radius_km": 50,
#     "affected_people": 1000,
#     "source_agency": "Agader Test",
#     "tags": ["test", "earthquake"]
# }

# r = requests.post("http://localhost:8000/v1/alerts", 
#                   headers=headers, 
#                   json=alert_data)
# print("Create Alert:", r.status_code, r.json())

# # ── Step 4: Fetch alerts again ─────────────────────────────
# r = requests.get("http://localhost:8000/v1/alerts?radius_km=50", headers=headers)
# print("Alerts now:", r.status_code, r.json())
# ── Clean duplicate test alerts ────────────────────────────



#check
# import requests

# headers = {"Authorization": f"Bearer {token}"}

# # Get all alerts
# r = requests.get("http://localhost:8000/v1/alerts?radius_km=500", headers=headers)
# alerts = r.json()["alerts"]
# print(f"Found {len(alerts)} alerts")

# # Delete all except the first one
# for alert in alerts[1:]:
#     r = requests.delete(f"http://localhost:8000/v1/alerts/{alert['id']}", headers=headers)
#     print(f"Deleted {alert['id']}: {r.status_code}")

# print("Done! Only 1 alert remaining.")



#notification

# Send a notification to all users
r = requests.post(
    "http://localhost:8000/v1/notifications/send",
    headers=headers,
    json={
        "title": "Test Notification",
        "body": "This is a test message from Agader",
        "type": "alert",
        "target_user_ids": None   # None = send to ALL users
    }
)
print("Send Notification:", r.status_code, r.json())