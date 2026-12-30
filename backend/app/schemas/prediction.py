from datetime import datetime
from pydantic import BaseModel


class HourlyForecastPointOut(BaseModel):
    hour_label: str
    forecast_for: datetime
    predicted_download_mbps: float
    predicted_saturation_pct: float
    predicted_weather: str
    quality_label: str
    outage_risk_pct: float
    is_best_download_window: bool


class BestDownloadWindowOut(BaseModel):
    zone_slug: str
    zone_name: str
    best_window_label: str
    peak_hour_label: str
    expected_download_mbps: float
    current_download_mbps: float
    file_size_gb: float
    estimated_minutes_now: int
    estimated_minutes_best: int
    advice: str


class ZoneForecastResponseOut(BaseModel):
    zone_slug: str
    zone_name: str
    current_weather: str
    generated_at: datetime
    hourly: list[HourlyForecastPointOut]
    best_download: BestDownloadWindowOut
    weak_speed_notice: str
    outage_risk_notice: str
