import random
from datetime import datetime, timedelta, timezone

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models import (
    Alert,
    DiagnosticReport,
    FiberBox,
    HourlyForecast,
    Region,
    Subscriber,
    Technician,
    TelemetryMetric,
    VirtualBoxSession,
    Zone,
)
from app.simulator.abidjan_profiles import (
    ABIDJAN_ZONES,
    HOURLY_LOAD_CURVES,
    SAMPLE_SUBSCRIBERS,
    SAMPLE_TECHNICIANS,
    ZoneProfile,
)


def classify_weather(download_mbps: float, base_download_mbps: float, latency_ms: float, packet_loss_pct: float, saturation_pct: float) -> str:
    ratio = download_mbps / max(base_download_mbps, 1.0)
    if ratio < 0.45 or latency_ms >= 55.0 or packet_loss_pct >= 2.5 or saturation_pct >= 90.0:
        return "RED"
    if ratio < 0.75 or latency_ms >= 28.0 or packet_loss_pct >= 0.8 or saturation_pct >= 72.0:
        return "ORANGE"
    return "GREEN"


def simulate_zone_snapshot(
    profile: ZoneProfile,
    timestamp: datetime,
    rng: random.Random,
    incident_mode: str | None = None,
) -> dict:
    hour = timestamp.hour
    weekday = timestamp.weekday()
    curve = HOURLY_LOAD_CURVES.get(profile.profile_type, HOURLY_LOAD_CURVES["RESIDENTIAL"])
    base_load = curve[hour]

    # Effet week-end : zones pro plus calmes, zones residentielles plus chargees
    if weekday >= 5:
        if profile.profile_type in {"BUSINESS_CBD", "COMMERCIAL", "COMMERCIAL_PORT"}:
            base_load *= 0.68
        else:
            base_load = min(0.95, base_load * 1.08)

    noise = rng.uniform(-0.05, 0.05)
    saturation = max(12.0, min(96.0, (base_load + noise) * 100.0))

    # Facteur de debit selon la charge du noeud
    load_penalty = max(0.32, 1.0 - max(0.0, (saturation - 45.0) / 110.0))
    download_mbps = profile.base_download_mbps * load_penalty * rng.uniform(0.94, 1.05)
    upload_mbps = profile.base_upload_mbps * load_penalty * rng.uniform(0.93, 1.05)
    latency_ms = profile.base_latency_ms + max(0.0, (saturation - 50.0) * 0.45) + rng.uniform(-1.5, 2.5)
    packet_loss_pct = max(0.0, (max(0.0, saturation - 65.0) * 0.04) + rng.uniform(0.0, 0.15))
    optical_dbm = profile.base_optical_dbm - rng.uniform(0.0, 1.2)
    node_temp_c = 38.0 + (saturation * 0.18) + rng.uniform(-1.0, 1.5)
    is_anomaly = False
    anomaly_score = round(rng.uniform(0.02, 0.18), 3)

    if incident_mode == "OUTAGE_CRITICAL":
        saturation = rng.uniform(91.0, 98.0)
        download_mbps = profile.base_download_mbps * rng.uniform(0.16, 0.28)
        upload_mbps = profile.base_upload_mbps * rng.uniform(0.14, 0.24)
        latency_ms = rng.uniform(68.0, 112.0)
        packet_loss_pct = rng.uniform(3.2, 6.5)
        optical_dbm = rng.uniform(-30.5, -27.5)
        node_temp_c = rng.uniform(61.0, 69.0)
        is_anomaly = True
        anomaly_score = round(rng.uniform(0.84, 0.96), 3)
    elif incident_mode == "OPTICAL_ATTENUATION":
        saturation = rng.uniform(76.0, 88.0)
        download_mbps = profile.base_download_mbps * rng.uniform(0.26, 0.40)
        upload_mbps = profile.base_upload_mbps * rng.uniform(0.22, 0.35)
        latency_ms = rng.uniform(56.0, 84.0)
        packet_loss_pct = rng.uniform(2.6, 4.4)
        optical_dbm = rng.uniform(-29.2, -26.8)
        node_temp_c = rng.uniform(52.0, 59.0)
        is_anomaly = True
        anomaly_score = round(rng.uniform(0.75, 0.89), 3)
    elif incident_mode == "CONGESTION_HIGH":
        saturation = rng.uniform(78.0, 87.0)
        download_mbps = profile.base_download_mbps * rng.uniform(0.48, 0.64)
        upload_mbps = profile.base_upload_mbps * rng.uniform(0.45, 0.62)
        latency_ms = rng.uniform(31.0, 44.0)
        packet_loss_pct = rng.uniform(0.9, 1.8)
        optical_dbm = profile.base_optical_dbm - rng.uniform(2.0, 3.8)
        node_temp_c = rng.uniform(50.0, 56.0)
        is_anomaly = True
        anomaly_score = round(rng.uniform(0.58, 0.74), 3)

    weather = classify_weather(
        download_mbps=download_mbps,
        base_download_mbps=profile.base_download_mbps,
        latency_ms=latency_ms,
        packet_loss_pct=packet_loss_pct,
        saturation_pct=saturation,
    )
    active_subs = int(profile.subscriber_count * (0.25 + 0.65 * (saturation / 100.0)))

    return {
        "recorded_at": timestamp,
        "download_mbps": round(download_mbps, 1),
        "upload_mbps": round(upload_mbps, 1),
        "latency_ms": round(latency_ms, 1),
        "packet_loss_pct": round(packet_loss_pct, 2),
        "optical_signal_dbm": round(optical_dbm, 1),
        "saturation_pct": round(saturation, 1),
        "node_temp_c": round(node_temp_c, 1),
        "active_subscribers": active_subs,
        "weather_status": weather,
        "is_anomaly": is_anomaly,
        "anomaly_score": anomaly_score,
    }


def seed_database(db: Session, days: int = 7, seed: int = 42) -> dict:
    rng = random.Random(seed)
    now = datetime.now(timezone.utc).replace(minute=0, second=0, microsecond=0)

    # 1. Regions (Abidjan active + autres villes CI pretes pour extension)
    region_defs = [
        ("ABJ", "District Autonome d'Abidjan & Environs", True),
        ("BKE", "Gbêkê (Bouaké)", False),
        ("YMK", "District Autonome de Yamoussoukro", False),
        ("SPD", "San-Pédro", False),
        ("KGO", "Poro (Korhogo)", False),
    ]
    for code, name, is_active in region_defs:
        existing = db.scalar(select(Region).where(Region.code == code))
        if not existing:
            db.add(Region(code=code, name=name, country_code="CI", is_active=is_active))
    db.flush()

    abidjan_region = db.scalar(select(Region).where(Region.code == "ABJ"))
    assert abidjan_region is not None

    # 2. 14 zones d'Abidjan et environs
    zones_by_slug: dict[str, Zone] = {}
    for profile in ABIDJAN_ZONES:
        zone = db.scalar(select(Zone).where(Zone.slug == profile.slug))
        if not zone:
            zone = Zone(
                region_id=abidjan_region.id,
                slug=profile.slug,
                name=profile.name,
                profile_type=profile.profile_type,
                latitude=profile.latitude,
                longitude=profile.longitude,
                nominal_capacity_mbps=profile.nominal_capacity_mbps,
                total_nodes=profile.total_nodes,
                online_nodes=profile.total_nodes,
                subscriber_count=profile.subscriber_count,
                criticality_weight=profile.criticality_weight,
            )
            db.add(zone)
            db.flush()
        zones_by_slug[profile.slug] = zone

    # 3. Historique de telemetrie horaire (7 jours x 24h x 14 zones = 2352 points)
    existing_metrics = db.scalar(select(func.count(TelemetryMetric.id))) or 0
    metrics_created = 0
    if existing_metrics == 0:
        total_hours = days * 24
        batch: list[TelemetryMetric] = []
        for profile in ABIDJAN_ZONES:
            zone = zones_by_slug[profile.slug]
            green_hours = 0
            last_snap: dict | None = None
            for offset in range(total_hours, -1, -1):
                ts = now - timedelta(hours=offset)
                incident_mode = None
                if offset <= 2 and profile.initial_incident:
                    incident_mode = profile.initial_incident
                elif offset > 4 and rng.random() < 0.025:
                    incident_mode = rng.choice(["CONGESTION_HIGH", "OPTICAL_ATTENUATION"])

                snap = simulate_zone_snapshot(profile, ts, rng, incident_mode=incident_mode)
                last_snap = snap
                if snap["weather_status"] != "RED":
                    green_hours += 1

                batch.append(TelemetryMetric(zone_id=zone.id, **snap))

            if last_snap:
                zone.current_weather = last_snap["weather_status"]
                zone.current_download_mbps = last_snap["download_mbps"]
                zone.current_upload_mbps = last_snap["upload_mbps"]
                zone.current_latency_ms = last_snap["latency_ms"]
                zone.current_packet_loss_pct = last_snap["packet_loss_pct"]
                zone.current_saturation_pct = last_snap["saturation_pct"]
                zone.availability_7d_pct = round((green_hours / (total_hours + 1)) * 100.0, 2)
                if last_snap["weather_status"] == "RED":
                    zone.online_nodes = max(1, zone.total_nodes - 2)
                elif last_snap["weather_status"] == "ORANGE":
                    zone.online_nodes = max(1, zone.total_nodes - 1)
                else:
                    zone.online_nodes = zone.total_nodes

        db.bulk_save_objects(batch)
        metrics_created = len(batch)
        db.flush()

    # 4. Previsions 24h initiales pour chaque zone
    existing_forecasts = db.scalar(select(func.count(HourlyForecast.id))) or 0
    if existing_forecasts == 0:
        forecast_rows: list[HourlyForecast] = []
        for profile in ABIDJAN_ZONES:
            zone = zones_by_slug[profile.slug]
            hourly_points = []
            for h in range(1, 25):
                ts = now + timedelta(hours=h)
                snap = simulate_zone_snapshot(profile, ts, rng, incident_mode=None)
                outage_risk = round(min(92.0, max(4.0, (snap["saturation_pct"] - 35.0) * 0.9)), 1)
                if profile.initial_incident == "OUTAGE_CRITICAL" and h <= 6:
                    outage_risk = 82.0
                    snap["weather_status"] = "RED"
                hourly_points.append((ts, snap, outage_risk))

            sorted_by_speed = sorted(hourly_points, key=lambda item: item[1]["download_mbps"], reverse=True)
            best_times = {item[0] for item in sorted_by_speed[:4]}

            for ts, snap, outage_risk in hourly_points:
                forecast_rows.append(
                    HourlyForecast(
                        zone_id=zone.id,
                        forecast_for=ts,
                        predicted_download_mbps=snap["download_mbps"],
                        predicted_saturation_pct=snap["saturation_pct"],
                        predicted_weather=snap["weather_status"],
                        outage_risk_pct=outage_risk,
                        is_best_download_window=ts in best_times,
                    )
                )
        db.bulk_save_objects(forecast_rows)
        db.flush()

    # 5. Abonnes & Box Fibre Moov + sessions Box Virtuelle (Phase 2)
    subscribers_by_phone: dict[str, Subscriber] = {}
    for sub_data in SAMPLE_SUBSCRIBERS:
        sub = db.scalar(select(Subscriber).where(Subscriber.phone_number == sub_data["phone_number"]))
        zone = zones_by_slug[sub_data["zone_slug"]]
        if not sub:
            sub = Subscriber(
                full_name=sub_data["full_name"],
                phone_number=sub_data["phone_number"],
                email=sub_data["email"],
                zone_id=zone.id,
                plan_name=sub_data["plan_name"],
                plan_speed_mbps=sub_data["plan_speed_mbps"],
            )
            db.add(sub)
            db.flush()

            optical = -28.4 if zone.current_weather == "RED" else -18.0
            box = FiberBox(
                subscriber_id=sub.id,
                box_code=sub_data["box_code"],
                virtual_box_code=sub_data["virtual_box_code"],
                model_name="HG8245W5",
                wifi_ssid=sub_data["wifi_ssid"],
                wifi_dual_band_active=True,
                connected_devices=sub_data["connected_devices"],
                optical_signal_dbm=optical,
                connection_status=sub_data["backup_status"],
            )
            db.add(box)
            db.flush()

            if sub_data["backup_status"] in {"EN_SECOURS", "BASCULEMENT"}:
                db.add(
                    VirtualBoxSession(
                        subscriber_id=sub.id,
                        box_id=box.id,
                        zone_id=zone.id,
                        relay_ssid=sub_data["wifi_ssid"],
                        backup_quota_gb=5.0,
                        consumed_gb=round(rng.uniform(0.3, 1.9), 2),
                        estimated_rate_gb_per_hour=0.8,
                        hotspot_active=True,
                        status=sub_data["backup_status"],
                    )
                )
        subscribers_by_phone[sub_data["phone_number"]] = sub

    # 6. Techniciens terrain Grand Abidjan
    for tech_data in SAMPLE_TECHNICIANS:
        existing_tech = db.scalar(select(Technician).where(Technician.phone_number == tech_data["phone_number"]))
        if not existing_tech:
            base_zone = zones_by_slug[tech_data["base_zone_slug"]]
            db.add(
                Technician(
                    full_name=tech_data["full_name"],
                    phone_number=tech_data["phone_number"],
                    team_name=tech_data["team_name"],
                    base_zone_id=base_zone.id,
                    specialty=tech_data["specialty"],
                    latitude=tech_data["latitude"],
                    longitude=tech_data["longitude"],
                    availability_status=tech_data["availability_status"],
                    active_interventions=1 if tech_data["availability_status"] == "EN_INTERVENTION" else 0,
                )
            )
    db.flush()

    # 7. Alertes initiales (actives + historiques de pannes evitees pour les stats)
    existing_alerts = db.scalar(select(func.count(Alert.id))) or 0
    if existing_alerts == 0:
        initial_alerts = [
            {
                "alert_code": "ALT-ABJ-001",
                "zone_slug": "abobo",
                "node_code": "N-AB-214",
                "alert_type": "OUTAGE_PREDICTED",
                "severity": "CRITIQUE",
                "priority_code": "P1",
                "priority_score": 94.0,
                "failure_probability_pct": 82.0,
                "horizon_hours": 6,
                "estimated_impacted": 320,
                "title": "Risque élevé de panne fibre",
                "description": "Charge +38% et température élevée détectées sur le noeud N-AB-214. Probabilité de coupure : 82% dans les 6 prochaines heures.",
                "status": "OPEN",
                "prevented_outage": False,
            },
            {
                "alert_code": "ALT-ABJ-002",
                "zone_slug": "port-bouet",
                "node_code": "N-PB-108",
                "alert_type": "OPTICAL_ATTENUATION",
                "severity": "CRITIQUE",
                "priority_code": "P1",
                "priority_score": 88.5,
                "failure_probability_pct": 76.0,
                "horizon_hours": 4,
                "estimated_impacted": 240,
                "title": "Atténuation optique sévère sur tronçon Vridi",
                "description": "Signal optique mesuré à -28,6 dBm avec perte de paquets en hausse sur la boucle Port-Bouët.",
                "status": "OPEN",
                "prevented_outage": False,
            },
            {
                "alert_code": "ALT-ABJ-003",
                "zone_slug": "yopougon",
                "node_code": "N-YP-312",
                "alert_type": "OUTAGE_ACTIVE",
                "severity": "HAUTE",
                "priority_code": "P2",
                "priority_score": 79.0,
                "failure_probability_pct": 68.0,
                "horizon_hours": 3,
                "estimated_impacted": 185,
                "title": "Fibre dégradée secteur Niangon",
                "description": "Baisse de débit soutenue et latence élevée détectées sur le noeud N-YP-312.",
                "status": "OPEN",
                "prevented_outage": False,
            },
            {
                "alert_code": "ALT-ABJ-004",
                "zone_slug": "treichville",
                "node_code": "N-TR-104",
                "alert_type": "SATURATION",
                "severity": "HAUTE",
                "priority_code": "P2",
                "priority_score": 71.0,
                "failure_probability_pct": 58.0,
                "horizon_hours": 5,
                "estimated_impacted": 95,
                "title": "Congestion réseau zone portuaire",
                "description": "Saturation supérieure à 80% sur l'agrégation Treichville.",
                "status": "OPEN",
                "prevented_outage": False,
            },
            {
                "alert_code": "ALT-ABJ-005",
                "zone_slug": "plateau",
                "node_code": "N-PL-201",
                "alert_type": "ANOMALY",
                "severity": "MOYENNE",
                "priority_code": "P3",
                "priority_score": 54.0,
                "failure_probability_pct": 34.0,
                "horizon_hours": 12,
                "estimated_impacted": 45,
                "title": "Maintenance préventive carte optique",
                "description": "Dérive thermique modérée relevée sur la baie principale Plateau.",
                "status": "OPEN",
                "prevented_outage": False,
            },
            {
                "alert_code": "ALT-ABJ-006",
                "zone_slug": "koumassi",
                "node_code": "N-KM-112",
                "alert_type": "SATURATION",
                "severity": "MOYENNE",
                "priority_code": "P4",
                "priority_score": 46.0,
                "failure_probability_pct": 29.0,
                "horizon_hours": 8,
                "estimated_impacted": 60,
                "title": "Contrôle de stabilité boucle Remblais",
                "description": "Variations ponctuelles de latence en fin d'après-midi.",
                "status": "OPEN",
                "prevented_outage": False,
            },
            {
                "alert_code": "ALT-ABJ-007",
                "zone_slug": "bingerville",
                "node_code": "N-BG-088",
                "alert_type": "SATURATION",
                "severity": "MOYENNE",
                "priority_code": "P4",
                "priority_score": 42.0,
                "failure_probability_pct": 25.0,
                "horizon_hours": 10,
                "estimated_impacted": 40,
                "title": "Montée en charge soirée lien Cocody-Bingerville",
                "description": "Trafic résidentiel en hausse de 18% par rapport à la semaine précédente.",
                "status": "OPEN",
                "prevented_outage": False,
            },
        ]

        for item in initial_alerts:
            zone = zones_by_slug[item.pop("zone_slug")]
            db.add(Alert(zone_id=zone.id, **item))

        # 28 pannes evitees resolues sur les 4 dernieres semaines (pour les statistiques mensuelles)
        weekly_counts = [(24, 4), (17, 6), (10, 8), (3, 10)]
        counter = 100
        zone_list = list(zones_by_slug.values())
        for days_ago, count in weekly_counts:
            for idx in range(count):
                counter += 1
                z = zone_list[counter % len(zone_list)]
                created = now - timedelta(days=days_ago - (idx % 3), hours=idx * 2)
                db.add(
                    Alert(
                        alert_code=f"ALT-PREV-{counter}",
                        zone_id=z.id,
                        node_code=f"N-{z.slug[:2].upper()}-{200 + idx}",
                        alert_type="OUTAGE_PREDICTED",
                        severity="HAUTE",
                        priority_code="P2",
                        priority_score=74.0,
                        failure_probability_pct=78.0,
                        horizon_hours=6,
                        estimated_impacted=150,
                        title=f"Intervention préventive réussie ({z.name})",
                        description="Maintenance effectuée avant coupure de service.",
                        clients_notified=True,
                        prevented_outage=True,
                        status="RESOLVED",
                        created_at=created,
                        resolved_at=created + timedelta(minutes=45),
                    )
                )

    # 8. Diagnostic initial pour l'abonnee de demonstration (Awa Konan)
    existing_diags = db.scalar(select(func.count(DiagnosticReport.id))) or 0
    if existing_diags == 0:
        awa = subscribers_by_phone["+2250101122334"]
        cocody = zones_by_slug["cocody"]
        db.add(
            DiagnosticReport(
                subscriber_id=awa.id,
                zone_id=cocody.id,
                download_mbps=428.0,
                upload_mbps=412.0,
                latency_ms=12.0,
                packet_loss_pct=0.0,
                optical_signal_dbm=-18.0,
                quality_label="Excellent",
                root_cause_code="RESEAU_NOMINAL",
                probable_cause="Aucune anomalie détectée sur votre ligne ni sur votre secteur Cocody.",
                recommendation="Votre connexion est optimale pour le streaming 4K, le télétravail et les téléchargements.",
                confidence_pct=96.0,
            )
        )

    db.commit()
    return {
        "regions": len(region_defs),
        "zones": len(ABIDJAN_ZONES),
        "telemetry_points_inserted": metrics_created,
        "subscribers": len(SAMPLE_SUBSCRIBERS),
        "technicians": len(SAMPLE_TECHNICIANS),
    }


def run_simulation_tick(db: Session) -> list[dict]:
    """Genere un nouveau point de telemetrie temps reel pour les 14 zones."""
    rng = random.Random()
    now = datetime.now(timezone.utc)
    profiles_by_slug = {p.slug: p for p in ABIDJAN_ZONES}
    zones = db.scalars(select(Zone)).all()
    results: list[dict] = []

    for zone in zones:
        profile = profiles_by_slug.get(zone.slug)
        if not profile:
            continue
        incident_mode = profile.initial_incident if zone.current_weather == "RED" else None
        if not incident_mode and zone.current_weather == "ORANGE":
            incident_mode = "CONGESTION_HIGH"

        snap = simulate_zone_snapshot(profile, now, rng, incident_mode=incident_mode)
        db.add(TelemetryMetric(zone_id=zone.id, **snap))

        zone.current_weather = snap["weather_status"]
        zone.current_download_mbps = snap["download_mbps"]
        zone.current_upload_mbps = snap["upload_mbps"]
        zone.current_latency_ms = snap["latency_ms"]
        zone.current_packet_loss_pct = snap["packet_loss_pct"]
        zone.current_saturation_pct = snap["saturation_pct"]
        results.append({"zone": zone.name, "weather": zone.current_weather, "download_mbps": zone.current_download_mbps})

    db.commit()
    return results
