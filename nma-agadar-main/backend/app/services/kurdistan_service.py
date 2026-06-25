"""
Live, real-world data for the Kurdistan region — weather, active fires, and
recent earthquakes — pulled from free public APIs (no scraping of map UIs):

  • Weather     -> Open-Meteo            (no API key required)
  • Fires       -> NASA FIRMS Area API   (free MAP_KEY, see config.py)
  • Earthquakes -> USGS Earthquake API   (no API key required)

All three are fetched concurrently and normalised into a single shape that's
easy for the Flutter app to drop straight onto a map.
"""
import asyncio
from datetime import datetime, timezone
from typing import Any, Dict, List

import httpx

from app.config import settings

# ── Region definition ───────────────────────────────────────────────────────
# Bounding box roughly covering Kurdistan (Iraqi Kurdistan core, plus the wider
# cultural region across SE Turkey / NW Iran / NE Syria). Tweak freely.
KURDISTAN_BBOX = {
    "west": 38.0,
    "south": 34.0,
    "east": 48.5,
    "north": 39.5,
}

# A few reference cities used as weather sample points (Open-Meteo's free
# endpoint is point-based, not area-based, so we sample several cities and
# let the map interpolate / show per-city chips).
KURDISTAN_CITIES = [
    {"name": "Erbil",         "lat": 36.191, "lon": 44.009},
    {"name": "Sulaymaniyah",  "lat": 35.563, "lon": 45.435},
    {"name": "Duhok",         "lat": 36.867, "lon": 42.989},
    {"name": "Kirkuk",        "lat": 35.468, "lon": 44.392},
    {"name": "Halabja",       "lat": 35.183, "lon": 45.967},
    {"name": "Diyarbakir",    "lat": 37.914, "lon": 40.230},
    {"name": "Mahabad",       "lat": 36.764, "lon": 45.717},
]

_HTTP_TIMEOUT = httpx.Timeout(10.0, connect=5.0)


# ── Weather (Open-Meteo) ─────────────────────────────────────────────────────
async def _fetch_city_weather(client: httpx.AsyncClient, city: dict) -> Dict[str, Any]:
    params = {
        "latitude": city["lat"],
        "longitude": city["lon"],
        "current": ",".join(
            [
                "temperature_2m",
                "relative_humidity_2m",
                "apparent_temperature",
                "precipitation",
                "weather_code",
                "wind_speed_10m",
                "wind_direction_10m",
            ]
        ),
        "timezone": "auto",
    }
    try:
        resp = await client.get("https://api.open-meteo.com/v1/forecast", params=params)
        resp.raise_for_status()
        data = resp.json()
        current = data.get("current", {})
        return {
            "name": city["name"],
            "latitude": city["lat"],
            "longitude": city["lon"],
            "temperatureC": current.get("temperature_2m"),
            "apparentTemperatureC": current.get("apparent_temperature"),
            "humidityPct": current.get("relative_humidity_2m"),
            "precipitationMm": current.get("precipitation"),
            "windSpeedKmh": current.get("wind_speed_10m"),
            "windDirectionDeg": current.get("wind_direction_10m"),
            "weatherCode": current.get("weather_code"),
            "observedAt": current.get("time"),
        }
    except (httpx.HTTPError, ValueError, KeyError):
        return {
            "name": city["name"],
            "latitude": city["lat"],
            "longitude": city["lon"],
            "error": "unavailable",
        }


async def get_weather() -> List[Dict[str, Any]]:
    async with httpx.AsyncClient(timeout=_HTTP_TIMEOUT) as client:
        results = await asyncio.gather(
            *[_fetch_city_weather(client, city) for city in KURDISTAN_CITIES]
        )
    return list(results)


# ── Active fires (NASA FIRMS) ────────────────────────────────────────────────
async def get_fires() -> List[Dict[str, Any]]:
    if not settings.nasa_firms_map_key:
        # Feature degrades gracefully — no key configured yet.
        return []

    bbox = f"{KURDISTAN_BBOX['west']},{KURDISTAN_BBOX['south']},{KURDISTAN_BBOX['east']},{KURDISTAN_BBOX['north']}"
    url = (
        f"https://firms.modaps.eosdis.nasa.gov/api/area/csv/"
        f"{settings.nasa_firms_map_key}/VIIRS_NOAA20_NRT/{bbox}/1"
    )
    try:
        async with httpx.AsyncClient(timeout=_HTTP_TIMEOUT) as client:
            resp = await client.get(url)
            resp.raise_for_status()
            text = resp.text
    except httpx.HTTPError:
        return []

    lines = [ln for ln in text.strip().splitlines() if ln.strip()]
    if len(lines) < 2:
        return []  # header only / no detections in range

    header = lines[0].split(",")
    fires: List[Dict[str, Any]] = []
    for line in lines[1:]:
        cols = line.split(",")
        if len(cols) != len(header):
            continue
        row = dict(zip(header, cols))
        try:
            fires.append(
                {
                    "latitude": float(row.get("latitude", 0)),
                    "longitude": float(row.get("longitude", 0)),
                    "brightnessK": float(row.get("bright_ti4", 0)) or None,
                    "confidence": row.get("confidence"),
                    "acquiredDate": row.get("acq_date"),
                    "acquiredTime": row.get("acq_time"),
                    "satellite": row.get("satellite"),
                    "frp": float(row.get("frp", 0)) or None,  # fire radiative power
                }
            )
        except ValueError:
            continue
    return fires


# ── Earthquakes (USGS) ───────────────────────────────────────────────────────
async def get_earthquakes(days: int = 30, min_magnitude: float = 2.5) -> List[Dict[str, Any]]:
    params = {
        "format": "geojson",
        "minlatitude": KURDISTAN_BBOX["south"],
        "maxlatitude": KURDISTAN_BBOX["north"],
        "minlongitude": KURDISTAN_BBOX["west"],
        "maxlongitude": KURDISTAN_BBOX["east"],
        "minmagnitude": min_magnitude,
        "orderby": "time",
    }
    # USGS wants an explicit time window for the "query" endpoint.
    from datetime import timedelta

    now = datetime.now(timezone.utc)
    params["starttime"] = (now - timedelta(days=days)).strftime("%Y-%m-%d")
    params["endtime"] = now.strftime("%Y-%m-%d")

    try:
        async with httpx.AsyncClient(timeout=_HTTP_TIMEOUT) as client:
            resp = await client.get(
                "https://earthquake.usgs.gov/fdsnws/event/1/query", params=params
            )
            resp.raise_for_status()
            data = resp.json()
    except (httpx.HTTPError, ValueError):
        return []

    quakes = []
    for feature in data.get("features", []):
        props = feature.get("properties", {})
        coords = feature.get("geometry", {}).get("coordinates", [None, None, None])
        lon, lat, depth = (coords + [None, None, None])[:3]
        if lat is None or lon is None:
            continue
        quake_time = props.get("time")
        quakes.append(
            {
                "id": feature.get("id"),
                "latitude": lat,
                "longitude": lon,
                "depthKm": depth,
                "magnitude": props.get("mag"),
                "place": props.get("place"),
                "occurredAt": (
                    datetime.fromtimestamp(quake_time / 1000, tz=timezone.utc).isoformat()
                    if quake_time
                    else None
                ),
                "url": props.get("url"),
            }
        )
    return quakes


# ── Combined overview ────────────────────────────────────────────────────────
async def get_overview() -> Dict[str, Any]:
    weather, fires, earthquakes = await asyncio.gather(
        get_weather(), get_fires(), get_earthquakes()
    )
    return {
        "region": "kurdistan",
        "bbox": KURDISTAN_BBOX,
        "fetchedAt": datetime.now(timezone.utc).isoformat(),
        "weather": weather,
        "fires": fires,
        "earthquakes": earthquakes,
        "firesEnabled": bool(settings.nasa_firms_map_key),
    }
