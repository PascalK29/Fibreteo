import math
from datetime import datetime, timedelta, timezone

import numpy as np
from sklearn.ensemble import RandomForestRegressor

from app.models.location import Zone
from app.models.telemetry import TelemetryMetric


def _time_features(dt: datetime) -> list[float]:
    hour_rad = 2.0 * math.pi * dt.hour / 24.0
    dow_rad = 2.0 * math.pi * dt.weekday() / 7.0
    is_weekend = 1.0 if dt.weekday() >= 5 else 0.0
    return [
        math.sin(hour_rad),
        math.cos(hour_rad),
        math.sin(dow_rad),
        math.cos(dow_rad),
        is_weekend,
    ]


def _weather_and_label(download_mbps: float, reference_mbps: float, saturation_pct: float) -> tuple[str, str]:
    ratio = download_mbps / max(reference_mbps, 1.0)
    if ratio < 0.45 or saturation_pct >= 88.0:
        return "RED", "Risque élevé"
    if ratio < 0.72 or saturation_pct >= 72.0:
        return "ORANGE", "Débit réduit"
    if ratio >= 0.88 and saturation_pct < 50.0:
        return "GREEN", "Excellent"
    return "GREEN", "Bon"


def forecast_zone_next_24h(
    zone: Zone,
    history: list[TelemetryMetric],
    now: datetime | None = None,
) -> list[dict]:
    """Prevoit le debit et la saturation heure par heure sur les 24 prochaines heures."""
    ref_time = (now or datetime.now(timezone.utc)).replace(minute=0, second=0, microsecond=0)
    reference_speed = max(float(zone.nominal_capacity_mbps) * 0.65, 400.0)

    if len(history) >= 24:
        x_train = np.array([_time_features(m.recorded_at) for m in history])
        y_down = np.array([m.download_mbps for m in history])
        y_sat = np.array([m.saturation_pct for m in history])
        reference_speed = float(np.percentile(y_down, 85))

        model_down = RandomForestRegressor(n_estimators=40, max_depth=8, random_state=42)
        model_sat = RandomForestRegressor(n_estimators=40, max_depth=8, random_state=42)
        model_down.fit(x_train, y_down)
        model_sat.fit(x_train, y_sat)

        future_times = [ref_time + timedelta(hours=h) for h in range(1, 25)]
        x_future = np.array([_time_features(ts) for ts in future_times])
        pred_downs = model_down.predict(x_future)
        pred_sats = model_sat.predict(x_future)
    else:
        future_times = [ref_time + timedelta(hours=h) for h in range(1, 25)]
        pred_downs = []
        pred_sats = []
        for ts in future_times:
            h = ts.hour
            is_peak = 18 <= h <= 22
            sat = 78.0 if is_peak else (22.0 if 1 <= h <= 6 else 48.0)
            down = zone.current_download_mbps * (0.72 if is_peak else 1.12)
            pred_downs.append(down)
            pred_sats.append(sat)

    points: list[dict] = []
    for idx, ts in enumerate(future_times):
        down_val = round(float(max(30.0, pred_downs[idx])), 1)
        sat_val = round(float(min(98.0, max(10.0, pred_sats[idx]))), 1)
        weather, quality_label = _weather_and_label(down_val, reference_speed, sat_val)
        outage_risk = round(float(min(94.0, max(3.0, (sat_val - 38.0) * 1.15))), 1)
        if zone.current_weather == "RED" and idx < 4:
            weather = "RED"
            quality_label = "Risque élevé"
            outage_risk = max(outage_risk, 78.0)

        points.append(
            {
                "hour_label": f"{ts.hour:02d}h",
                "forecast_for": ts,
                "predicted_download_mbps": down_val,
                "predicted_saturation_pct": sat_val,
                "predicted_weather": weather,
                "quality_label": quality_label,
                "outage_risk_pct": outage_risk,
                "is_best_download_window": False,
            }
        )

    best_indices = sorted(
        range(len(points)),
        key=lambda i: (points[i]["predicted_download_mbps"], -points[i]["predicted_saturation_pct"]),
        reverse=True,
    )[:4]
    for i in best_indices:
        points[i]["is_best_download_window"] = True

    return points


def compute_best_download_recommendation(
    zone: Zone,
    points: list[dict],
    file_size_gb: float = 10.0,
) -> dict:
    best_pt = max(points, key=lambda p: p["predicted_download_mbps"])
    # Fenetre contigue optimale de 4 heures pour eviter un intervalle decoupe autour de minuit
    window_size = min(4, len(points))
    best_start_idx = 0
    best_window_avg = -1.0
    for i in range(len(points) - window_size + 1):
        window = points[i : i + window_size]
        avg_speed = sum(p["predicted_download_mbps"] for p in window) / window_size
        if avg_speed > best_window_avg:
            best_window_avg = avg_speed
            best_start_idx = i

    start_h = points[best_start_idx]["forecast_for"].hour
    end_h = (points[best_start_idx + window_size - 1]["forecast_for"].hour + 1) % 24

    current_speed = max(zone.current_download_mbps, 15.0)
    best_speed = max(best_pt["predicted_download_mbps"], 30.0)
    total_megabits = file_size_gb * 8192.0

    mins_now = max(1, round(total_megabits / current_speed / 60.0))
    mins_best = max(1, round(total_megabits / best_speed / 60.0))

    weak_hours = [p["hour_label"] for p in points if p["predicted_weather"] in {"ORANGE", "RED"}]
    if weak_hours:
        advice = f"Évitez les gros téléchargements vers {weak_hours[0]} à {weak_hours[-1]}. Privilégiez {start_h:02d}h - {end_h:02d}h."
    else:
        advice = f"Réseau fluide sur {zone.name}. Créneau le plus rapide autour de {best_pt['hour_label']}."

    return {
        "zone_slug": zone.slug,
        "zone_name": zone.name,
        "best_window_label": f"{start_h:02d}h00 - {end_h:02d}h00",
        "peak_hour_label": best_pt["hour_label"],
        "expected_download_mbps": best_pt["predicted_download_mbps"],
        "current_download_mbps": round(zone.current_download_mbps, 1),
        "file_size_gb": file_size_gb,
        "estimated_minutes_now": mins_now,
        "estimated_minutes_best": mins_best,
        "advice": advice,
    }
