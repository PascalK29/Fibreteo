from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.schemas.prediction import BestDownloadWindowOut, ZoneForecastResponseOut
from app.services.prediction_service import get_zone_forecast

router = APIRouter(prefix="/predictions", tags=["Prévisions Débit & Téléchargement"])


@router.get("/{zone_slug}", response_model=ZoneForecastResponseOut)
def read_zone_predictions(
    zone_slug: str,
    file_size_gb: float = Query(default=10.0, ge=0.5, le=200.0),
    db: Session = Depends(get_db),
) -> ZoneForecastResponseOut:
    try:
        return get_zone_forecast(db, zone_slug=zone_slug, file_size_gb=file_size_gb)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc


@router.get("/{zone_slug}/best-download-time", response_model=BestDownloadWindowOut)
def read_best_download_time(
    zone_slug: str,
    file_size_gb: float = Query(default=10.0, ge=0.5, le=200.0),
    db: Session = Depends(get_db),
) -> BestDownloadWindowOut:
    try:
        forecast = get_zone_forecast(db, zone_slug=zone_slug, file_size_gb=file_size_gb)
        return forecast.best_download
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
