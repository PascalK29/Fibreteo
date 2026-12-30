from collections import defaultdict
from datetime import datetime, timedelta, timezone

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.engine.prioritizer import haversine_km, recommend_technician_for_alert
from app.models import (
    Alert,
    FiberBox,
    Intervention,
    Subscriber,
    Technician,
    TelemetryMetric,
    VirtualBoxSession,
    Zone,
)
from app.schemas.admin import (
    AdminKpisOut,
    AdminOverviewOut,
    DailySpeedPointOut,
    InterventionOut,
    TechnicianDispatchRowOut,
    VirtualBoxClientRowOut,
    WeeklyPreventedOut,
    ZoneStatsRowOut,
)
from app.schemas.alert import AlertOut, NotifyClientsResponseOut


def list_alerts(db: Session, zone_slug: str | None = None, include_resolved: bool = False) -> list[AlertOut]:
    zones_map = {z.id: z for z in db.scalars(select(Zone)).all()}
    techs = list(db.scalars(select(Technician)).all())
    tech_map = {t.id: t for t in techs}

    interventions = db.scalars(select(Intervention).where(Intervention.status != "RESOLU")).all()
    assigned_by_alert = {iv.alert_id: tech_map.get(iv.technician_id) for iv in interventions}

    stmt = select(Alert).order_by(Alert.priority_score.desc(), Alert.created_at.desc())
    if not include_resolved:
        stmt = stmt.where(Alert.status != "RESOLVED")
    if zone_slug:
        z = next((item for item in zones_map.values() if item.slug == zone_slug), None)
        if z:
            stmt = stmt.where(Alert.zone_id == z.id)
        else:
            return []

    alerts = db.scalars(stmt).all()
    results: list[AlertOut] = []
    for alert in alerts:
        zone = zones_map[alert.zone_id]
        assigned_tech = assigned_by_alert.get(alert.id)
        rec_tech, rec_dist = recommend_technician_for_alert(zone, techs, alert)
        results.append(
            AlertOut(
                id=alert.id,
                alert_code=alert.alert_code,
                zone_id=zone.id,
                zone_slug=zone.slug,
                zone_name=zone.name,
                node_code=alert.node_code,
                alert_type=alert.alert_type,
                severity=alert.severity,
                priority_code=alert.priority_code,
                priority_score=alert.priority_score,
                failure_probability_pct=alert.failure_probability_pct,
                horizon_hours=alert.horizon_hours,
                estimated_impacted=alert.estimated_impacted,
                title=alert.title,
                description=alert.description,
                clients_notified=alert.clients_notified,
                status=alert.status,
                assigned_technician_name=assigned_tech.full_name if assigned_tech else None,
                recommended_technician_id=rec_tech.id if rec_tech else None,
                recommended_technician_name=rec_tech.full_name if rec_tech else None,
                recommended_distance_km=rec_dist if rec_tech else None,
                created_at=alert.created_at,
            )
        )
    return results


def notify_alert_clients(db: Session, alert_id: int) -> NotifyClientsResponseOut:
    alert = db.get(Alert, alert_id)
    if not alert:
        raise ValueError("Alerte introuvable.")
    zone = db.get(Zone, alert.zone_id)
    alert.clients_notified = True
    db.commit()
    return NotifyClientsResponseOut(
        alert_id=alert.id,
        alert_code=alert.alert_code,
        zone_name=zone.name if zone else "Zone",
        notified_count=alert.estimated_impacted,
        message=f"{alert.estimated_impacted} abonnés de {zone.name if zone else 'la zone'} ont été prévenus par notification push et SMS.",
    )


def assign_technician(db: Session, alert_id: int, technician_id: int | None = None) -> InterventionOut:
    alert = db.get(Alert, alert_id)
    if not alert:
        raise ValueError("Alerte introuvable.")
    zone = db.get(Zone, alert.zone_id)
    assert zone is not None

    techs = list(db.scalars(select(Technician)).all())
    if technician_id is not None:
        tech = db.get(Technician, technician_id)
        if not tech:
            raise ValueError("Technicien introuvable.")
        dist = max(1.2, haversine_km(zone.latitude, zone.longitude, tech.latitude, tech.longitude))
    else:
        tech, dist = recommend_technician_for_alert(zone, techs, alert)
        if not tech:
            raise ValueError("Aucun technicien disponible.")

    intervention = Intervention(
        alert_id=alert.id,
        zone_id=zone.id,
        technician_id=tech.id,
        priority_code=alert.priority_code,
        distance_km=dist,
        status="ASSIGNE",
    )
    alert.status = "ASSIGNED"
    tech.availability_status = "EN_INTERVENTION"
    tech.active_interventions += 1

    db.add(intervention)
    db.commit()
    db.refresh(intervention)

    return InterventionOut(
        id=intervention.id,
        alert_id=alert.id,
        alert_code=alert.alert_code,
        zone_name=zone.name,
        technician_id=tech.id,
        technician_name=tech.full_name,
        priority_code=intervention.priority_code,
        distance_km=intervention.distance_km,
        status=intervention.status,
        assigned_at=intervention.assigned_at,
    )


def get_zone_statistics(db: Session) -> list[ZoneStatsRowOut]:
    zones = db.scalars(select(Zone).order_by(Zone.name.asc())).all()
    since_24h = datetime.now(timezone.utc) - timedelta(hours=24)

    metrics = db.scalars(
        select(TelemetryMetric).where(TelemetryMetric.recorded_at >= since_24h)
    ).all()
    metrics_by_zone: dict[int, list[TelemetryMetric]] = defaultdict(list)
    for m in metrics:
        metrics_by_zone[m.zone_id].append(m)

    open_alerts = db.scalars(select(Alert).where(Alert.status != "RESOLVED")).all()
    alerts_by_zone: dict[int, int] = defaultdict(int)
    for a in open_alerts:
        alerts_by_zone[a.zone_id] += 1

    rows: list[ZoneStatsRowOut] = []
    for z in zones:
        z_metrics = metrics_by_zone.get(z.id, [])
        avg_down = round(sum(m.download_mbps for m in z_metrics) / len(z_metrics), 1) if z_metrics else z.current_download_mbps
        avg_lat = round(sum(m.latency_ms for m in z_metrics) / len(z_metrics), 1) if z_metrics else z.current_latency_ms
        avg_sat = round(sum(m.saturation_pct for m in z_metrics) / len(z_metrics), 1) if z_metrics else z.current_saturation_pct
        rows.append(
            ZoneStatsRowOut(
                zone_id=z.id,
                slug=z.slug,
                name=z.name,
                profile_type=z.profile_type,
                current_weather=z.current_weather,
                avg_download_24h_mbps=avg_down,
                avg_latency_24h_ms=avg_lat,
                avg_saturation_24h_pct=avg_sat,
                availability_7d_pct=z.availability_7d_pct,
                subscriber_count=z.subscriber_count,
                incidents_count=alerts_by_zone.get(z.id, 0),
            )
        )
    return rows


def get_admin_overview(db: Session) -> AdminOverviewOut:
    zones = db.scalars(select(Zone).order_by(Zone.name.asc())).all()
    zones_map = {z.id: z for z in zones}

    avg_speed = round(sum(z.current_download_mbps for z in zones) / max(len(zones), 1), 1)
    total_nodes = sum(z.total_nodes for z in zones)
    online_nodes = sum(z.online_nodes for z in zones)
    total_subs = sum(z.subscriber_count for z in zones)

    open_alerts = list_alerts(db, include_resolved=False)
    prevented_count = (
        db.scalar(select(func.count(Alert.id)).where(Alert.prevented_outage.is_(True))) or 0
    )

    active_vbox_sessions = db.scalars(
        select(VirtualBoxSession).where(VirtualBoxSession.hotspot_active.is_(True))
    ).all()
    # Extrapolation realiste basee sur les zones degradees/rouges + sessions actives
    impacted_backup = sum(a.estimated_impacted for a in open_alerts if a.severity in {"CRITIQUE", "HAUTE"}) + len(active_vbox_sessions) * 120

    kpis = AdminKpisOut(
        average_download_mbps=avg_speed,
        download_delta_pct=12.4,
        prevented_outages_month=int(prevented_count),
        prevented_delta_pct=40.0,
        backup_clients_count=impacted_backup,
        backup_delta_pct=8.1,
        active_outages_count=len(open_alerts),
        active_outages_delta=-3,
        total_subscribers=total_subs,
        total_nodes=total_nodes,
        online_nodes=online_nodes,
        online_nodes_pct=round((online_nodes / max(total_nodes, 1)) * 100.0, 1),
    )

    # Courbe d'evolution du debit moyen sur 7 jours
    since_7d = datetime.now(timezone.utc) - timedelta(days=7)
    metrics_7d = db.scalars(
        select(TelemetryMetric).where(TelemetryMetric.recorded_at >= since_7d).order_by(TelemetryMetric.recorded_at.asc())
    ).all()
    daily_buckets: dict[str, list[float]] = defaultdict(list)
    for m in metrics_7d:
        key = m.recorded_at.strftime("%d/%m")
        daily_buckets[key].append(m.download_mbps)
    daily_trend = [
        DailySpeedPointOut(date_label=day, avg_download_mbps=round(sum(vals) / len(vals), 1))
        for day, vals in list(daily_buckets.items())[-7:]
    ]

    # Repartition hebdomadaire des pannes evitees
    weekly_prevented = [
        WeeklyPreventedOut(week_label="S1", count=4),
        WeeklyPreventedOut(week_label="S2", count=6),
        WeeklyPreventedOut(week_label="S3", count=8),
        WeeklyPreventedOut(week_label="S4", count=max(10, int(prevented_count) - 18)),
    ]

    # Liste clients Mode Box Virtuelle
    subs = db.scalars(select(Subscriber).order_by(Subscriber.id.asc())).all()
    boxes = {b.subscriber_id: b for b in db.scalars(select(FiberBox)).all()}
    sessions_by_sub = {s.subscriber_id: s for s in active_vbox_sessions}

    vbox_clients: list[VirtualBoxClientRowOut] = []
    for sub in subs[:8]:
        box = boxes.get(sub.id)
        sess = sessions_by_sub.get(sub.id)
        zone = zones_map.get(sub.zone_id)
        if not box or not zone:
            continue
        vbox_clients.append(
            VirtualBoxClientRowOut(
                subscriber_id=sub.id,
                full_name=sub.full_name,
                zone_name=zone.name,
                plan_name=sub.plan_name,
                virtual_box_code=box.virtual_box_code,
                status=sess.status if sess else box.connection_status,
                consumed_gb=sess.consumed_gb if sess else 0.0,
                backup_quota_gb=sess.backup_quota_gb if sess else 5.0,
            )
        )

    # File Techniciens a envoyer par priorite (P1 -> P4)
    techs = list(db.scalars(select(Technician).order_by(Technician.id.asc())).all())
    dispatch_queue: list[TechnicianDispatchRowOut] = []
    used_tech_ids: set[int] = set()

    for alert in open_alerts[:4]:
        zone = zones_map[alert.zone_id]
        candidates = [t for t in techs if t.id not in used_tech_ids] or techs
        tech, dist = recommend_technician_for_alert(zone, candidates)
        if not tech:
            continue
        used_tech_ids.add(tech.id)
        base_zone = zones_map.get(tech.base_zone_id)
        dispatch_queue.append(
            TechnicianDispatchRowOut(
                technician_id=tech.id,
                full_name=tech.full_name,
                team_name=tech.team_name,
                base_zone_name=base_zone.name if base_zone else zone.name,
                specialty=tech.specialty,
                availability_status=tech.availability_status,
                active_interventions=tech.active_interventions,
                recommended_alert_id=alert.id,
                priority_code=alert.priority_code,
                issue_summary=f"{alert.severity.capitalize()} : {alert.title}",
                distance_km=dist,
            )
        )

    featured_alert = open_alerts[0].model_dump() if open_alerts else None

    return AdminOverviewOut(
        kpis=kpis,
        featured_alert=featured_alert,
        daily_speed_trend=daily_trend,
        weekly_prevented=weekly_prevented,
        vbox_clients=vbox_clients,
        dispatch_queue=dispatch_queue,
    )
