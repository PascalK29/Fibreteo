from datetime import datetime
from pydantic import BaseModel


class AlertOut(BaseModel):
    id: int
    alert_code: str
    zone_id: int
    zone_slug: str
    zone_name: str
    node_code: str
    alert_type: str
    severity: str
    priority_code: str
    priority_score: float
    failure_probability_pct: float
    horizon_hours: int
    estimated_impacted: int
    title: str
    description: str
    clients_notified: bool
    status: str
    assigned_technician_name: str | None = None
    recommended_technician_id: int | None = None
    recommended_technician_name: str | None = None
    recommended_distance_km: float | None = None
    created_at: datetime


class NotifyClientsResponseOut(BaseModel):
    alert_id: int
    alert_code: str
    zone_name: str
    notified_count: int
    message: str
