-- ============================================================================
-- Données de référence initiales : Régions CI + 14 zones du Grand Abidjan
-- ============================================================================

INSERT INTO regions (code, name, country_code, is_active) VALUES
    ('ABJ', 'District Autonome d''Abidjan & Environs', 'CI', TRUE),
    ('BKE', 'Gbêkê (Bouaké)', 'CI', FALSE),
    ('YMK', 'District Autonome de Yamoussoukro', 'CI', FALSE),
    ('SPD', 'San-Pédro', 'CI', FALSE),
    ('KGO', 'Poro (Korhogo)', 'CI', FALSE)
ON CONFLICT (code) DO NOTHING;

INSERT INTO zones (
    region_id, slug, name, profile_type, latitude, longitude,
    nominal_capacity_mbps, total_nodes, online_nodes, subscriber_count, criticality_weight
)
SELECT
    r.id, v.slug, v.name, v.profile_type, v.lat, v.lng,
    v.cap, v.nodes, v.nodes, v.subs, v.crit
FROM regions r
JOIN (VALUES
    ('abobo',        'Abobo',        'RESIDENTIAL_DENSE', 5.4161, -4.0159, 1000, 18, 1850, 1.10),
    ('adjame',       'Adjamé',       'COMMERCIAL',        5.3510, -4.0235, 1000,  9,  690, 1.15),
    ('attecoube',    'Attécoubé',    'RESIDENTIAL',       5.3375, -4.0398, 1000,  7,  480, 1.00),
    ('cocody',       'Cocody',       'RESIDENTIAL_PRO',   5.3599, -3.9870, 1000, 24, 2420, 1.25),
    ('koumassi',     'Koumassi',     'MIXED_INDUSTRIAL',  5.2974, -3.9510, 1000,  9,  980, 1.05),
    ('marcory',      'Marcory',      'MIXED_BUSINESS',    5.3022, -3.9825, 1000, 11, 1180, 1.20),
    ('plateau',      'Plateau',      'BUSINESS_CBD',      5.3235, -4.0206, 2000, 14,  940, 1.35),
    ('port-bouet',   'Port-Bouët',   'AIRPORT_COASTAL',   5.2587, -3.9265, 1000,  7,  790, 1.20),
    ('treichville',  'Treichville',  'COMMERCIAL_PORT',   5.2995, -4.0068, 1000,  8,  720, 1.15),
    ('yopougon',     'Yopougon',     'RESIDENTIAL_DENSE', 5.3364, -4.0850, 1000, 22, 2310, 1.15),
    ('anyama',       'Anyama',       'PERIURBAN',         5.4946, -4.0518, 1000,  6,  310, 0.90),
    ('bingerville',  'Bingerville',  'RESIDENTIAL_GROWTH',5.3558, -3.8854, 1000,  8,  590, 1.00),
    ('songon',       'Songon',       'PERIURBAN',         5.3186, -4.2481, 1000,  4,  195, 0.85),
    ('grand-bassam', 'Grand-Bassam', 'COASTAL_TECH',      5.2118, -3.7388, 1000,  5,  412, 1.05)
) AS v(slug, name, profile_type, lat, lng, cap, nodes, subs, crit)
ON r.code = 'ABJ'
ON CONFLICT (slug) DO NOTHING;
