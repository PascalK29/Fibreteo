from datetime import datetime, timezone

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.engine.forecaster import compute_best_download_recommendation, forecast_zone_next_24h
from app.models import HourlyForecast, TelemetryMetric, Zone
from app.schemas.prediction import BestDownloadWindowOut, HourlyForecastPointOut, ZoneForecastResponseOut


def get_zone_forecast(db: Session, zone_slug: str, file_size_gb: float = 10.0) -> ZoneForecastResponseOut:
    zone = db.scalar(select(Zone).where(Zone.slug == zone_slug))
    if not zone:
        raise ValueError(f"Zone inconnue : {zone_slug}")

    history = list(
        db.scalars(
            select(TelemetryMetric)
            .where(TelemetryMetric.zone_id == zone.id)
            .order_by(TelemetryMetric.recorded_at.desc())
            .limit(168)
        ).all()
    )
    history.reverse()

    now = datetime.now(timezone.utc)
    points = forecast_zone_next_24h(zone=zone, history=history, now=now)

    # Persistence des dernieres previsions pour suivi historique
    db.execute(delete(HourlyForecast).where(HourlyForecast.zone_id == zone.id))
    db.bulk_save_objects(
        [
            HourlyForecast(
                zone_id=zone.id,
                forecast_for=p["forecast_for"],
                predicted_download_mbps=p["predicted_download_mbps"],
                predicted_saturation_pct=p["predicted_saturation_pct"],
                predicted_weather=p["predicted_weather"],
                outage_risk_pct=p["outage_risk_pct"],
                is_best_download_window=p["is_best_download_window"],
            )
            for p in points
        ]
    )
    db.commit()

    best_dl = compute_best_download_recommendation(zone=zone, points=points, file_size_gb=file_size_gb)

    weak_slots = [p for p in points if p["predicted_weather"] == "ORANGE"]
    red_slots = [p for p in points if p["predicted_weather"] == "RED" or p["outage_risk_pct"] >= 65.0]

    weak_notice = (
        f"Débit réduit probable entre {weak_slots[0]['hour_label']} et {weak_slots[-1]['hour_label']} sur {zone.name}."
        if weak_slots
        else f"Débit stable attendu au cours des 24 prochaines heures sur {zone.name}."
    )
    risk_notice = (
        f"Risque élevé détecté autour de {red_slots[0]['hour_label']} ({red_slots[0]['outage_risk_pct']:.0f}%) sur {zone.name}."
        if red_slots
        else f"Aucun risque majeur de coupure prévu sur {zone.name}."
    )

    return ZoneForecastResponseOut(
        zone_slug=zone.slug,
        zone_name=zone.name,
        current_weather=zone.current_weather,
        generated_at=now,
        hourly=[HourlyForecastPointOut(**p) for p in points],
        best_download=BestDownloadWindowOut(**best_dl),
        weak_speed_notice=weak_notice,
        outage_risk_notice=risk_notice,
    )
