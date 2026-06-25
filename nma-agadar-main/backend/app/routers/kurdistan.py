"""
Live regional data for Kurdistan — weather, active fires, earthquakes.

Sourced from free, public, real-data APIs (Open-Meteo, NASA FIRMS, USGS) — no
scraping of third-party map UIs. Public endpoint: any signed-in user can view
this, same trust level as browsing alerts.
"""
from fastapi import APIRouter, Depends

from app.dependencies import get_current_user
from app.services import kurdistan_service

router = APIRouter(prefix="/kurdistan", tags=["Kurdistan Live Overview"])


@router.get("/overview", response_model=dict)
async def get_kurdistan_overview(current_user: dict = Depends(get_current_user)):
    """Weather + fires + earthquakes for the Kurdistan region, in one call."""
    return await kurdistan_service.get_overview()


@router.get("/weather", response_model=dict)
async def get_kurdistan_weather(current_user: dict = Depends(get_current_user)):
    return {"weather": await kurdistan_service.get_weather()}


@router.get("/fires", response_model=dict)
async def get_kurdistan_fires(current_user: dict = Depends(get_current_user)):
    return {"fires": await kurdistan_service.get_fires()}


@router.get("/earthquakes", response_model=dict)
async def get_kurdistan_earthquakes(current_user: dict = Depends(get_current_user)):
    return {"earthquakes": await kurdistan_service.get_earthquakes()}
