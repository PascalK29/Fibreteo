from datetime import datetime

from sqlalchemy import BigInteger, Boolean, DateTime, Float, ForeignKey, Integer, String, UniqueConstraint, func
from sqlalchemy.orm import Mapped, mapped_column

from app.core.database import Base


class TelemetryMetric(Base):
    __tablename__ = "telemetry_metrics"

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, index=True)
    zone_id: Mapped[int] = mapped_column(ForeignKey("zones.id", ondelete="CASCADE"), nullable=False, index=True)
    recorded_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    download_mbps: Mapped[float] = mapped_column(Float, nullable=False)
    upload_mbps: Mapped[float] = mapped_column(Float, nullable=False)
    latency_ms: Mapped[float] = mapped_column(Float, nullable=False)
    packet_loss_pct: Mapped[float] = mapped_column(Float, nullable=False)
    optical_signal_dbm: Mapped[float] = mapped_column(Float, nullable=False)
    saturation_pct: Mapped[float] = mapped_column(Float, nullable=False)
    node_temp_c: Mapped[float] = mapped_column(Float, default=42.0, nullable=False)
    active_subscribers: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    weather_status: Mapped[str] = mapped_column(String(16), nullable=False)
    is_anomaly: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    anomaly_score: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)


class HourlyForecast(Base):
    __tablename__ = "hourly_forecasts"
    __table_args__ = (UniqueConstraint("zone_id", "forecast_for", name="uq_hourly_forecast_zone_time"),)

    id: Mapped[int] = mapped_column(BigInteger, primary_key=True, index=True)
    zone_id: Mapped[int] = mapped_column(ForeignKey("zones.id", ondelete="CASCADE"), nullable=False, index=True)
    forecast_for: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    predicted_download_mbps: Mapped[float] = mapped_column(Float, nullable=False)
    predicted_saturation_pct: Mapped[float] = mapped_column(Float, nullable=False)
    predicted_weather: Mapped[str] = mapped_column(String(16), nullable=False)
    outage_risk_pct: Mapped[float] = mapped_column(Float, default=5.0, nullable=False)
    is_best_download_window: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    generated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
