from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import FiberBox, Subscriber, VirtualBoxSession, Zone
from app.schemas.virtual_box import VirtualBoxStatusOut, VirtualBoxToggleRequest


def _resolve_subscriber_and_zone(db: Session, subscriber_id: int, zone_slug: str | None = None) -> tuple[Subscriber, FiberBox, Zone]:
    subscriber = db.get(Subscriber, subscriber_id)
    if not subscriber:
        subscriber = db.scalar(select(Subscriber).order_by(Subscriber.id.asc()).limit(1))
    if not subscriber:
        raise ValueError("Aucun abonné trouvé.")

    box = db.scalar(select(FiberBox).where(FiberBox.subscriber_id == subscriber.id))
    if not box:
        raise ValueError("Aucune box fibre associée.")

    zone = db.scalar(select(Zone).where(Zone.slug == zone_slug)) if zone_slug else db.get(Zone, subscriber.zone_id)
    if not zone:
        zone = db.get(Zone, subscriber.zone_id)
    assert zone is not None
    return subscriber, box, zone


def get_virtual_box_status(db: Session, subscriber_id: int = 1, zone_slug: str | None = None) -> VirtualBoxStatusOut:
    subscriber, box, zone = _resolve_subscriber_and_zone(db, subscriber_id, zone_slug)
    active_session = db.scalar(
        select(VirtualBoxSession)
        .where(VirtualBoxSession.subscriber_id == subscriber.id, VirtualBoxSession.hotspot_active.is_(True))
        .order_by(VirtualBoxSession.activated_at.desc())
        .limit(1)
    )

    outage_detected = zone.current_weather == "RED" or box.optical_signal_dbm <= -27.0
    eligible = outage_detected or zone.current_weather == "ORANGE"
    outage_msg = (
        f"Coupure signal optique détectée sur {zone.name}"
        if outage_detected
        else (f"Débit dégradé sur {zone.name} : relais 4G+ disponible en secours" if eligible else f"Fibre active et stable sur {zone.name}")
    )

    return VirtualBoxStatusOut(
        subscriber_id=subscriber.id,
        subscriber_name=subscriber.full_name,
        zone_slug=zone.slug,
        zone_name=zone.name,
        box_code=box.box_code,
        virtual_box_code=box.virtual_box_code,
        model_name=box.model_name,
        wifi_ssid=box.wifi_ssid,
        outage_detected=outage_detected,
        outage_message=outage_msg,
        eligible=eligible,
        auto_failover_enabled=True,
        hotspot_active=bool(active_session),
        status=active_session.status if active_session else box.connection_status,
        backup_quota_gb=active_session.backup_quota_gb if active_session else 5.0,
        consumed_gb=active_session.consumed_gb if active_session else 0.0,
        estimated_rate_gb_per_hour=active_session.estimated_rate_gb_per_hour if active_session else 0.8,
        activated_at=active_session.activated_at if active_session else None,
    )


def toggle_virtual_box(db: Session, payload: VirtualBoxToggleRequest) -> VirtualBoxStatusOut:
    subscriber, box, zone = _resolve_subscriber_and_zone(db, payload.subscriber_id, payload.zone_slug)
    active_sessions = db.scalars(
        select(VirtualBoxSession).where(
            VirtualBoxSession.subscriber_id == subscriber.id,
            VirtualBoxSession.hotspot_active.is_(True),
        )
    ).all()

    if payload.activate:
        if not active_sessions:
            db.add(
                VirtualBoxSession(
                    subscriber_id=subscriber.id,
                    box_id=box.id,
                    zone_id=zone.id,
                    relay_ssid=box.wifi_ssid,
                    backup_quota_gb=5.0,
                    consumed_gb=0.1,
                    estimated_rate_gb_per_hour=0.8,
                    hotspot_active=True,
                    status="EN_SECOURS",
                )
            )
        box.connection_status = "EN_SECOURS"
    else:
        now = datetime.now(timezone.utc)
        for sess in active_sessions:
            sess.hotspot_active = False
            sess.status = "TERMINE"
            sess.deactivated_at = now
        box.connection_status = "EN_LIGNE"

    db.commit()
    return get_virtual_box_status(db, subscriber_id=subscriber.id, zone_slug=zone.slug)
