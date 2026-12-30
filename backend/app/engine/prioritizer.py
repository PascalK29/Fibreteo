import math

from app.models.location import Zone
from app.models.operations import Alert, Technician


def haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    radius = 6371.0
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)
    a = (
        math.sin(dlat / 2.0) ** 2
        + math.cos(math.radians(lat1))
        * math.cos(math.radians(lat2))
        * math.sin(dlon / 2.0) ** 2
    )
    c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a))
    return round(radius * c, 1)


def compute_priority_score(
    severity: str,
    estimated_impacted: int,
    criticality_weight: float,
    failure_probability_pct: float,
    open_minutes: float = 15.0,
) -> tuple[float, str]:
    severity_map = {"CRITIQUE": 100.0, "HAUTE": 76.0, "MOYENNE": 52.0, "INFO": 25.0}
    sev_score = severity_map.get(severity, 50.0)
    impact_score = min(100.0, (estimated_impacted / 400.0) * 100.0)
    crit_score = min(100.0, criticality_weight * 74.0)
    duration_score = min(100.0, (open_minutes / 90.0) * 100.0)

    composite = (
        0.35 * sev_score
        + 0.25 * impact_score
        + 0.15 * crit_score
        + 0.15 * failure_probability_pct
        + 0.10 * duration_score
    )
    score = round(min(100.0, max(5.0, composite)), 1)

    if score >= 82.0:
        return score, "P1"
    if score >= 68.0:
        return score, "P2"
    if score >= 50.0:
        return score, "P3"
    return score, "P4"


def recommend_technician_for_alert(
    zone: Zone,
    technicians: list[Technician],
    alert: Alert | None = None,
) -> tuple[Technician | None, float]:
    """Selectionne le technicien le plus pertinent (disponibilite, proximite GPS, charge)."""
    if not technicians:
        return None, 0.0

    def rank_key(tech: Technician) -> tuple[int, float, int]:
        availability_penalty = 0 if tech.availability_status == "DISPONIBLE" else (1 if tech.availability_status == "EN_INTERVENTION" else 2)
        dist = haversine_km(zone.latitude, zone.longitude, tech.latitude, tech.longitude)
        return (availability_penalty, dist + tech.active_interventions * 2.5, tech.active_interventions)

    best = min(technicians, key=rank_key)
    distance = haversine_km(zone.latitude, zone.longitude, best.latitude, best.longitude)
    return best, max(distance, 1.2)
