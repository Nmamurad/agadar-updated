from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager

from app.firebase_admin_setup import initialize_firebase
from app.routers import alerts, notifications, emergency_contacts, statistics, users, check_in, kurdistan, sos


@asynccontextmanager
async def lifespan(app: FastAPI):
    initialize_firebase()
    yield


app = FastAPI(
    title="Agader Emergency API",
    description="Backend for the Agader disaster alert & emergency management app",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Routers ───────────────────────────────────────────────────────────────────
app.include_router(alerts.router,              prefix="/v1")
app.include_router(notifications.router,       prefix="/v1")
app.include_router(emergency_contacts.router,  prefix="/v1")
app.include_router(statistics.router,          prefix="/v1")
app.include_router(users.router,               prefix="/v1")
app.include_router(check_in.router,            prefix="/v1")
app.include_router(kurdistan.router,           prefix="/v1")
app.include_router(sos.router,                 prefix="/v1")


@app.get("/v1/health", tags=["Health"])
async def health_check():
    return {"status": "ok", "service": "agader-api", "version": "1.0.0"}
