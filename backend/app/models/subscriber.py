from datetime import datetime

from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


class Subscriber(Base):
    __tablename__ = "subscribers"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    phone_number: Mapped[str] = mapped_column(String(32), unique=True, nullable=False)
    email: Mapped[str | None] = mapped_column(String(160), nullable=True)
    zone_id: Mapped[int] = mapped_column(ForeignKey("zones.id", ondelete="RESTRICT"), nullable=False, index=True)
    plan_name: Mapped[str] = mapped_column(String(80), default="Fibre 500 Mbps", nullable=False)
    plan_speed_mbps: Mapped[int] = mapped_column(Integer, default=500, nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    fiber_box: Mapped["FiberBox | None"] = relationship(back_populates="subscriber", uselist=False)


class FiberBox(Base):
    __tablename__ = "fiber_boxes"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    subscriber_id: Mapped[int] = mapped_column(ForeignKey("subscribers.id", ondelete="CASCADE"), unique=True, nullable=False)
    box_code: Mapped[str] = mapped_column(String(32), unique=True, nullable=False)
    virtual_box_code: Mapped[str] = mapped_column(String(32), unique=True, nullable=False)
    model_name: Mapped[str] = mapped_column(String(64), default="HG8245W5", nullable=False)
    wifi_ssid: Mapped[str] = mapped_column(String(64), default="Moov_Maison_5G", nullable=False)
    wifi_dual_band_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    connected_devices: Mapped[int] = mapped_column(Integer, default=6, nullable=False)
    optical_signal_dbm: Mapped[float] = mapped_column(Float, default=-18.0, nullable=False)
    connection_status: Mapped[str] = mapped_column(String(24), default="EN_LIGNE", nullable=False)
    last_seen_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    subscriber: Mapped["Subscriber"] = relationship(back_populates="fiber_box")


class VirtualBoxSession(Base):
    __tablename__ = "virtual_box_sessions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    subscriber_id: Mapped[int] = mapped_column(ForeignKey("subscribers.id", ondelete="CASCADE"), nullable=False, index=True)
    box_id: Mapped[int] = mapped_column(ForeignKey("fiber_boxes.id", ondelete="CASCADE"), nullable=False)
    zone_id: Mapped[int] = mapped_column(ForeignKey("zones.id", ondelete="CASCADE"), nullable=False)
    alert_id: Mapped[int | None] = mapped_column(ForeignKey("alerts.id", ondelete="SET NULL"), nullable=True)
    relay_ssid: Mapped[str] = mapped_column(String(64), nullable=False)
    backup_quota_gb: Mapped[float] = mapped_column(Float, default=5.0, nullable=False)
    consumed_gb: Mapped[float] = mapped_column(Float, default=0.0, nullable=False)
    estimated_rate_gb_per_hour: Mapped[float] = mapped_column(Float, default=0.8, nullable=False)
    hotspot_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="EN_SECOURS", nullable=False)
    activated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    deactivated_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
