from datetime import datetime
from pydantic import BaseModel


class VirtualBoxStatusOut(BaseModel):
    subscriber_id: int
    subscriber_name: str
    zone_slug: str
    zone_name: str
    box_code: str
    virtual_box_code: str
    model_name: str
    wifi_ssid: str
    outage_detected: bool
    outage_message: str
    eligible: bool
    auto_failover_enabled: bool
    hotspot_active: bool
    status: str
    backup_quota_gb: float
    consumed_gb: float
    estimated_rate_gb_per_hour: float
    activated_at: datetime | None = None


class VirtualBoxToggleRequest(BaseModel):
    subscriber_id: int = 1
    zone_slug: str | None = None
    activate: bool = True
