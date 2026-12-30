-- ============================================================================
-- Moov Fibrétéo (Moov Africa Côte d'Ivoire)
-- Schéma PostgreSQL complet (Abidjan & extension nationale Côte d'Ivoire)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ----------------------------------------------------------------------------
-- 1. RÉGIONS & ZONES GÉOGRAPHIQUES (Scalable à toute la Côte d'Ivoire)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS regions (
    id              SERIAL PRIMARY KEY,
    code            VARCHAR(16) NOT NULL UNIQUE,
    name            VARCHAR(100) NOT NULL,
    country_code    VARCHAR(4) NOT NULL DEFAULT 'CI',
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS zones (
    id                      SERIAL PRIMARY KEY,
    region_id               INTEGER NOT NULL REFERENCES regions(id) ON DELETE RESTRICT,
    slug                    VARCHAR(64) NOT NULL UNIQUE,
    name                    VARCHAR(100) NOT NULL,
    profile_type            VARCHAR(40) NOT NULL,          -- BUSINESS, RESIDENTIAL_DENSE, MIXED, INDUSTRIAL, PERIURBAN
    latitude                DOUBLE PRECISION NOT NULL,
    longitude               DOUBLE PRECISION NOT NULL,
    nominal_capacity_mbps   INTEGER NOT NULL DEFAULT 1000,
    total_nodes             INTEGER NOT NULL DEFAULT 10,
    online_nodes            INTEGER NOT NULL DEFAULT 10,
    subscriber_count        INTEGER NOT NULL DEFAULT 0,
    criticality_weight      DOUBLE PRECISION NOT NULL DEFAULT 1.0, -- Pondération de criticité (ex: Plateau = 1.35)
    current_weather         VARCHAR(16) NOT NULL DEFAULT 'GREEN' CHECK (current_weather IN ('GREEN', 'ORANGE', 'RED')),
    current_download_mbps   DOUBLE PRECISION NOT NULL DEFAULT 600.0,
    current_upload_mbps     DOUBLE PRECISION NOT NULL DEFAULT 400.0,
    current_latency_ms      DOUBLE PRECISION NOT NULL DEFAULT 12.0,
    current_packet_loss_pct DOUBLE PRECISION NOT NULL DEFAULT 0.1,
    current_saturation_pct  DOUBLE PRECISION NOT NULL DEFAULT 35.0,
    availability_7d_pct     DOUBLE PRECISION NOT NULL DEFAULT 99.0,
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_zones_region ON zones(region_id);
CREATE INDEX IF NOT EXISTS idx_zones_weather ON zones(current_weather);

-- ----------------------------------------------------------------------------
-- 2. ABONNÉS & BOX FIBRE MOOV
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS subscribers (
    id                  SERIAL PRIMARY KEY,
    full_name           VARCHAR(120) NOT NULL,
    phone_number        VARCHAR(32) NOT NULL UNIQUE,
    email               VARCHAR(160),
    zone_id             INTEGER NOT NULL REFERENCES zones(id) ON DELETE RESTRICT,
    plan_name           VARCHAR(80) NOT NULL DEFAULT 'Fibre 500 Mbps',
    plan_speed_mbps     INTEGER NOT NULL DEFAULT 500,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_subscribers_zone ON subscribers(zone_id);

CREATE TABLE IF NOT EXISTS fiber_boxes (
    id                      SERIAL PRIMARY KEY,
    subscriber_id           INTEGER NOT NULL UNIQUE REFERENCES subscribers(id) ON DELETE CASCADE,
    box_code                VARCHAR(32) NOT NULL UNIQUE,   -- ex: CI-ABJ-482917
    virtual_box_code        VARCHAR(32) NOT NULL UNIQUE,   -- ex: BV-88412
    model_name              VARCHAR(64) NOT NULL DEFAULT 'HG8245W5',
    wifi_ssid               VARCHAR(64) NOT NULL DEFAULT 'Moov_Maison_5G',
    wifi_dual_band_active   BOOLEAN NOT NULL DEFAULT TRUE,
    connected_devices       INTEGER NOT NULL DEFAULT 6,
    optical_signal_dbm      DOUBLE PRECISION NOT NULL DEFAULT -18.0,
    connection_status       VARCHAR(24) NOT NULL DEFAULT 'EN_LIGNE' CHECK (connection_status IN ('EN_LIGNE', 'DEGRADE', 'HORS_LIGNE', 'EN_SECOURS')),
    last_seen_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 3. TÉLÉMÉTRIE HORODATÉE & PRÉVISIONS HEURE PAR HEURE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS telemetry_metrics (
    id                  BIGSERIAL PRIMARY KEY,
    zone_id             INTEGER NOT NULL REFERENCES zones(id) ON DELETE CASCADE,
    recorded_at         TIMESTAMPTZ NOT NULL,
    download_mbps       DOUBLE PRECISION NOT NULL,
    upload_mbps         DOUBLE PRECISION NOT NULL,
    latency_ms          DOUBLE PRECISION NOT NULL,
    packet_loss_pct     DOUBLE PRECISION NOT NULL,
    optical_signal_dbm  DOUBLE PRECISION NOT NULL,
    saturation_pct      DOUBLE PRECISION NOT NULL,
    node_temp_c         DOUBLE PRECISION NOT NULL DEFAULT 42.0,
    active_subscribers  INTEGER NOT NULL DEFAULT 0,
    weather_status      VARCHAR(16) NOT NULL CHECK (weather_status IN ('GREEN', 'ORANGE', 'RED')),
    is_anomaly          BOOLEAN NOT NULL DEFAULT FALSE,
    anomaly_score       DOUBLE PRECISION NOT NULL DEFAULT 0.0
);

-- Index optimisé séries temporelles (prêt pour migration TimescaleDB)
CREATE INDEX IF NOT EXISTS idx_telemetry_zone_time ON telemetry_metrics(zone_id, recorded_at DESC);
CREATE INDEX IF NOT EXISTS idx_telemetry_anomaly ON telemetry_metrics(is_anomaly, recorded_at DESC);

CREATE TABLE IF NOT EXISTS hourly_forecasts (
    id                      BIGSERIAL PRIMARY KEY,
    zone_id                 INTEGER NOT NULL REFERENCES zones(id) ON DELETE CASCADE,
    forecast_for            TIMESTAMPTZ NOT NULL,
    predicted_download_mbps DOUBLE PRECISION NOT NULL,
    predicted_saturation_pct DOUBLE PRECISION NOT NULL,
    predicted_weather       VARCHAR(16) NOT NULL CHECK (predicted_weather IN ('GREEN', 'ORANGE', 'RED')),
    outage_risk_pct         DOUBLE PRECISION NOT NULL DEFAULT 5.0,
    is_best_download_window BOOLEAN NOT NULL DEFAULT FALSE,
    generated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (zone_id, forecast_for)
);

CREATE INDEX IF NOT EXISTS idx_forecasts_zone_time ON hourly_forecasts(zone_id, forecast_for);

-- ----------------------------------------------------------------------------
-- 4. DIAGNOSTICS FIBRESENSE (HISTORIQUE DES TESTS ABONNÉS)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS diagnostic_reports (
    id                      BIGSERIAL PRIMARY KEY,
    subscriber_id           INTEGER REFERENCES subscribers(id) ON DELETE SET NULL,
    zone_id                 INTEGER NOT NULL REFERENCES zones(id) ON DELETE CASCADE,
    download_mbps           DOUBLE PRECISION NOT NULL,
    upload_mbps             DOUBLE PRECISION NOT NULL,
    latency_ms              DOUBLE PRECISION NOT NULL,
    packet_loss_pct         DOUBLE PRECISION NOT NULL,
    optical_signal_dbm      DOUBLE PRECISION NOT NULL,
    quality_label           VARCHAR(32) NOT NULL,          -- Excellent, Bon, Débit réduit, Panne détectée
    root_cause_code         VARCHAR(48) NOT NULL,          -- RESEAU_NOMINAL, SATURATION_POINTE, PANNE_ZONE, SIGNAL_OPTIQUE_FAIBLE, WIFI_LOCAL
    probable_cause          TEXT NOT NULL,
    recommendation          TEXT NOT NULL,
    confidence_pct          DOUBLE PRECISION NOT NULL,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_diagnostics_zone_time ON diagnostic_reports(zone_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_diagnostics_sub ON diagnostic_reports(subscriber_id, created_at DESC);

-- ----------------------------------------------------------------------------
-- 5. ALERTES, TECHNICIENS & INTERVENTIONS (ADMIN NOC MOOV)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS alerts (
    id                      SERIAL PRIMARY KEY,
    alert_code              VARCHAR(24) NOT NULL UNIQUE,   -- ex: ALT-2025-001
    zone_id                 INTEGER NOT NULL REFERENCES zones(id) ON DELETE CASCADE,
    node_code               VARCHAR(32) NOT NULL,          -- ex: N-AB-214
    alert_type              VARCHAR(32) NOT NULL CHECK (alert_type IN ('OUTAGE_PREDICTED', 'OUTAGE_ACTIVE', 'SATURATION', 'OPTICAL_ATTENUATION', 'ANOMALY')),
    severity                VARCHAR(16) NOT NULL CHECK (severity IN ('CRITIQUE', 'HAUTE', 'MOYENNE', 'INFO')),
    priority_code           VARCHAR(4) NOT NULL CHECK (priority_code IN ('P1', 'P2', 'P3', 'P4')),
    priority_score          DOUBLE PRECISION NOT NULL,     -- 0 à 100
    failure_probability_pct DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    horizon_hours           INTEGER NOT NULL DEFAULT 6,
    estimated_impacted      INTEGER NOT NULL DEFAULT 0,
    title                   VARCHAR(160) NOT NULL,
    description             TEXT NOT NULL,
    clients_notified        BOOLEAN NOT NULL DEFAULT FALSE,
    prevented_outage        BOOLEAN NOT NULL DEFAULT FALSE,
    status                  VARCHAR(24) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'ASSIGNED', 'IN_PROGRESS', 'RESOLVED')),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at             TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_alerts_status_prio ON alerts(status, priority_score DESC);
CREATE INDEX IF NOT EXISTS idx_alerts_zone ON alerts(zone_id);

CREATE TABLE IF NOT EXISTS technicians (
    id                      SERIAL PRIMARY KEY,
    full_name               VARCHAR(120) NOT NULL,
    phone_number            VARCHAR(32) NOT NULL UNIQUE,
    team_name               VARCHAR(80) NOT NULL,          -- ex: Équipe Nord, Équipe Ouest
    base_zone_id            INTEGER NOT NULL REFERENCES zones(id) ON DELETE RESTRICT,
    specialty               VARCHAR(80) NOT NULL,
    latitude                DOUBLE PRECISION NOT NULL,
    longitude               DOUBLE PRECISION NOT NULL,
    availability_status     VARCHAR(24) NOT NULL DEFAULT 'DISPONIBLE' CHECK (availability_status IN ('DISPONIBLE', 'EN_INTERVENTION', 'EN_PAUSE')),
    active_interventions    INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS interventions (
    id                      SERIAL PRIMARY KEY,
    alert_id                INTEGER NOT NULL REFERENCES alerts(id) ON DELETE CASCADE,
    zone_id                 INTEGER NOT NULL REFERENCES zones(id) ON DELETE CASCADE,
    technician_id           INTEGER NOT NULL REFERENCES technicians(id) ON DELETE RESTRICT,
    priority_code           VARCHAR(4) NOT NULL CHECK (priority_code IN ('P1', 'P2', 'P3', 'P4')),
    distance_km             DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    status                  VARCHAR(24) NOT NULL DEFAULT 'ASSIGNE' CHECK (status IN ('ASSIGNE', 'EN_ROUTE', 'EN_COURS', 'RESOLU')),
    assigned_at             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    started_at              TIMESTAMPTZ,
    resolved_at             TIMESTAMPTZ,
    resolution_notes        TEXT
);

CREATE INDEX IF NOT EXISTS idx_interventions_status ON interventions(status);
CREATE INDEX IF NOT EXISTS idx_interventions_tech ON interventions(technician_id);

-- ----------------------------------------------------------------------------
-- 6. PHASE 2 : BOX VIRTUELLE (BASCULE SMARTPHONE EN RELAIS WI-FI 4G/5G)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS virtual_box_sessions (
    id                          SERIAL PRIMARY KEY,
    subscriber_id               INTEGER NOT NULL REFERENCES subscribers(id) ON DELETE CASCADE,
    box_id                      INTEGER NOT NULL REFERENCES fiber_boxes(id) ON DELETE CASCADE,
    zone_id                     INTEGER NOT NULL REFERENCES zones(id) ON DELETE CASCADE,
    alert_id                    INTEGER REFERENCES alerts(id) ON DELETE SET NULL,
    relay_ssid                  VARCHAR(64) NOT NULL,
    backup_quota_gb             DOUBLE PRECISION NOT NULL DEFAULT 5.0,
    consumed_gb                 DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    estimated_rate_gb_per_hour  DOUBLE PRECISION NOT NULL DEFAULT 0.8,
    hotspot_active              BOOLEAN NOT NULL DEFAULT TRUE,
    status                      VARCHAR(24) NOT NULL DEFAULT 'EN_SECOURS' CHECK (status IN ('EN_LIGNE', 'BASCULEMENT', 'EN_SECOURS', 'TERMINE')),
    activated_at                TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deactivated_at              TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_vbox_sessions_active ON virtual_box_sessions(hotspot_active, status);
CREATE INDEX IF NOT EXISTS idx_vbox_sessions_sub ON virtual_box_sessions(subscriber_id);
