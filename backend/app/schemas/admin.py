from datetime import datetime
from pydantic import BaseModel


class AdminKpisOut(BaseModel):
    average_download_mbps: float
    download_delta_pct: float
    prevented_outages_month: int
    prevented_delta_pct: float
    backup_clients_count: int
    backup_delta_pct: float
    active_outages_count: int
    active_outages_delta: int
    total_subscribers: int
    total_nodes: int
    online_nodes: int
    online_nodes_pct: float


class DailySpeedPointOut(BaseModel):
    date_label: str
    avg_download_mbps: float


class WeeklyPreventedOut(BaseModel):
    week_label: str
    count: int


class VirtualBoxClientRowOut(BaseModel):
    subscriber_id: int
    full_name: str
    zone_name: str
    plan_name: str
    virtual_box_code: str
    status: str
    consumed_gb: float
    backup_quota_gb: float


class TechnicianDispatchRowOut(BaseModel):
    technician_id: int
    full_name: str
    team_name: str
    base_zone_name: str
    specialty: str
    availability_status: str
    active_interventions: int
    recommended_alert_id: int | None = None
    priority_code: str | None = None
    issue_summary: str | None = None
    distance_km: float | None = None


class AssignTechnicianRequest(BaseModel):
    alert_id: int
    technician_id: int | None = None


class InterventionOut(BaseModel):
    id: int
    alert_id: int
    alert_code: str
    zone_name: str
    technician_id: int
    technician_name: str
    priority_code: str
    distance_km: float
    status: str
    assigned_at: datetime


class ZoneStatsRowOut(BaseModel):
    zone_id: int
    slug: str
    name: str
    profile_type: str
    current_weather: str
    avg_download_24h_mbps: float
    avg_latency_24h_ms: float
    avg_saturation_24h_pct: float
    availability_7d_pct: float
    subscriber_count: int
    incidents_count: int


class AdminOverviewOut(BaseModel):
    kpis: AdminKpisOut
    featured_alert: dict | None
    daily_speed_trend: list[DailySpeedPointOut]
    weekly_prevented: list[WeeklyPreventedOut]
    vbox_clients: list[VirtualBoxClientRowOut]
    dispatch_queue: list[TechnicianDispatchRowOut]
