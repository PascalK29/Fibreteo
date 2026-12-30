from datetime import datetime

from sqlalchemy import Boolean, DateTime, Float, ForeignKey, Integer, String, func
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.core.database import Base


class Region(Base):
    __tablename__ = "regions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    code: Mapped[str] = mapped_column(String(16), unique=True, nullable=False)
    name: Mapped[str] = mapped_column(String(100), nullable=False)
    country_code: Mapped[str] = mapped_column(String(4), default="CI", nullable=False)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    zones: Mapped[list["Zone"]] = relationship(back_populates="region")


class Zone(Base):
    __tablename__ = "zones"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, index=True)
    region_id: Mapped[int] = mapped_column(ForeignKey("regions.id", ondelete="RESTRICT"), nullable=False, index=True)
    slug: Mapped[str] = mapped_column(String(64), unique=True, nullable=False)
    name: Mapped[str] = mapped_column(String(100), nullable=False)
    profile_type: Mapped[str] = mapped_column(String(40), nullable=False)
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    nominal_capacity_mbps: Mapped[int] = mapped_column(Integer, default=1000, nullable=False)
    total_nodes: Mapped[int] = mapped_column(Integer, default=10, nullable=False)
    online_nodes: Mapped[int] = mapped_column(Integer, default=10, nullable=False)
    subscriber_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    criticality_weight: Mapped[float] = mapped_column(Float, default=1.0, nullable=False)
    current_weather: Mapped[str] = mapped_column(String(16), default="GREEN", nullable=False, index=True)
    current_download_mbps: Mapped[float] = mapped_column(Float, default=600.0, nullable=False)
    current_upload_mbps: Mapped[float] = mapped_column(Float, default=400.0, nullable=False)
    current_latency_ms: Mapped[float] = mapped_column(Float, default=12.0, nullable=False)
    current_packet_loss_pct: Mapped[float] = mapped_column(Float, default=0.1, nullable=False)
    current_saturation_pct: Mapped[float] = mapped_column(Float, default=35.0, nullable=False)
    availability_7d_pct: Mapped[float] = mapped_column(Float, default=99.0, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())

    region: Mapped["Region"] = relationship(back_populates="zones")
