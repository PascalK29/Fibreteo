from datetime import datetime
from pydantic import BaseModel, ConfigDict, Field


class DiagnosticRunRequest(BaseModel):
    zone_slug: str = Field(default="cocody")
    subscriber_id: int | None = None
    measured_download_mbps: float | None = Field(default=None, ge=0.0)
    measured_upload_mbps: float | None = Field(default=None, ge=0.0)
    measured_latency_ms: float | None = Field(default=None, ge=0.0)
    measured_packet_loss_pct: float | None = Field(default=None, ge=0.0, le=100.0)
    local_wifi_rssi_dbm: float | None = Field(default=-55.0, ge=-100.0, le=-20.0)


class FiberBoxStateOut(BaseModel):
    box_code: str
    virtual_box_code: str
    model_name: str
    wifi_ssid: str
    wifi_dual_band_active: bool
    connected_devices: int
    optical_signal_dbm: float
    connection_status: str


class DiagnosticResultOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    zone_slug: str
    zone_name: str
    subscriber_name: str | None = None
    download_mbps: float
    upload_mbps: float
    latency_ms: float
    packet_loss_pct: float
    optical_signal_dbm: float
    quality_label: str
    root_cause_code: str
    probable_cause: str
    recommendation: str
    confidence_pct: float
    zone_weather: str
    box_state: FiberBoxStateOut | None = None
    created_at: datetime
