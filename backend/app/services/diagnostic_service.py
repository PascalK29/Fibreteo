import random

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.engine.fibresense_engine import diagnose_fibresense
from app.models import DiagnosticReport, FiberBox, Subscriber, Zone
from app.schemas.diagnostic import DiagnosticResultOut, DiagnosticRunRequest, FiberBoxStateOut


def run_diagnostic(db: Session, payload: DiagnosticRunRequest) -> DiagnosticResultOut:
    zone = db.scalar(select(Zone).where(Zone.slug == payload.zone_slug))
    if not zone:
        zone = db.scalar(select(Zone).order_by(Zone.id.asc()))
    if not zone:
        raise ValueError("Aucune zone disponible en base de données.")

    subscriber: Subscriber | None = None
    box: FiberBox | None = None
    if payload.subscriber_id is not None:
        subscriber = db.get(Subscriber, payload.subscriber_id)
    if subscriber is None:
        subscriber = db.scalar(select(Subscriber).where(Subscriber.zone_id == zone.id).limit(1))
    if subscriber is None:
        subscriber = db.scalar(select(Subscriber).order_by(Subscriber.id.asc()).limit(1))
    if subscriber is not None:
        box = db.scalar(select(FiberBox).where(FiberBox.subscriber_id == subscriber.id))

    rng = random.Random()
    download = payload.measured_download_mbps if payload.measured_download_mbps is not None else round(zone.current_download_mbps * rng.uniform(0.95, 1.04), 1)
    upload = payload.measured_upload_mbps if payload.measured_upload_mbps is not None else round(zone.current_upload_mbps * rng.uniform(0.94, 1.04), 1)
    latency = payload.measured_latency_ms if payload.measured_latency_ms is not None else round(zone.current_latency_ms * rng.uniform(0.95, 1.06), 1)
    packet_loss = payload.measured_packet_loss_pct if payload.measured_packet_loss_pct is not None else zone.current_packet_loss_pct
    optical = box.optical_signal_dbm if box else (-28.0 if zone.current_weather == "RED" else -18.2)
    if zone.current_weather == "RED":
        optical = min(optical, -27.6)

    analysis = diagnose_fibresense(
        zone=zone,
        download_mbps=download,
        upload_mbps=upload,
        latency_ms=latency,
        packet_loss_pct=packet_loss,
        optical_signal_dbm=optical,
        local_wifi_rssi_dbm=payload.local_wifi_rssi_dbm or -55.0,
    )

    report = DiagnosticReport(
        subscriber_id=subscriber.id if subscriber else None,
        zone_id=zone.id,
        download_mbps=download,
        upload_mbps=upload,
        latency_ms=latency,
        packet_loss_pct=packet_loss,
        optical_signal_dbm=optical,
        quality_label=analysis["quality_label"],
        root_cause_code=analysis["root_cause_code"],
        probable_cause=analysis["probable_cause"],
        recommendation=analysis["recommendation"],
        confidence_pct=analysis["confidence_pct"],
    )
    db.add(report)
    db.commit()
    db.refresh(report)

    box_state = None
    if box:
        box_state = FiberBoxStateOut(
            box_code=box.box_code,
            virtual_box_code=box.virtual_box_code,
            model_name=box.model_name,
            wifi_ssid=box.wifi_ssid,
            wifi_dual_band_active=box.wifi_dual_band_active,
            connected_devices=box.connected_devices,
            optical_signal_dbm=optical,
            connection_status="HORS_LIGNE" if zone.current_weather == "RED" else box.connection_status,
        )

    return DiagnosticResultOut(
        id=report.id,
        zone_slug=zone.slug,
        zone_name=zone.name,
        subscriber_name=subscriber.full_name if subscriber else "Abonné Moov",
        download_mbps=report.download_mbps,
        upload_mbps=report.upload_mbps,
        latency_ms=report.latency_ms,
        packet_loss_pct=report.packet_loss_pct,
        optical_signal_dbm=report.optical_signal_dbm,
        quality_label=report.quality_label,
        root_cause_code=report.root_cause_code,
        probable_cause=report.probable_cause,
        recommendation=report.recommendation,
        confidence_pct=report.confidence_pct,
        zone_weather=zone.current_weather,
        box_state=box_state,
        created_at=report.created_at,
    )
