from datetime import datetime
from pydantic import BaseModel, ConfigDict


class ZoneWeatherOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    slug: str
    name: str
    profile_type: str
    latitude: float
    longitude: float
    nominal_capacity_mbps: int
    total_nodes: int
    online_nodes: int
    subscriber_count: int
    current_weather: str
    current_download_mbps: float
    current_upload_mbps: float
    current_latency_ms: float
    current_packet_loss_pct: float
    current_saturation_pct: float
    availability_7d_pct: float
    updated_at: datetime | None = None


class WeatherSummaryOut(BaseModel):
    region_name: str
    total_zones: int
    green_count: int
    orange_count: int
    red_count: int
    total_nodes: int
    online_nodes: int
    online_ratio_pct: float
    zones: list[ZoneWeatherOut]
