from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.zone import WeatherSummaryOut, ZoneWeatherOut
from app.services.zone_service import get_weather_summary, get_zone_by_slug

router = APIRouter(prefix="/zones", tags=["Météo Fibre & Zones"])


@router.get("/weather", response_model=WeatherSummaryOut)
def read_weather_summary(db: Session = Depends(get_db)) -> WeatherSummaryOut:
    return get_weather_summary(db)


@router.get("/{zone_slug}", response_model=ZoneWeatherOut)
def read_zone_detail(zone_slug: str, db: Session = Depends(get_db)) -> ZoneWeatherOut:
    zone = get_zone_by_slug(db, zone_slug)
    if not zone:
        raise HTTPException(status_code=404, detail=f"Zone introuvable : {zone_slug}")
    return ZoneWeatherOut.model_validate(zone)
