-- savahub_extended_seed.sql
-- Prošireni seed podaci: dodatni smještaji, marine, rute, atrakcije, eventi
-- Pokreni NAKON savahub_seed.sql

BEGIN;

-- ============================================================================
-- 1) Dodatne lokacije
-- ============================================================================

-- Ljubljana, Slovenija
INSERT INTO core.location (
    location_id, admin_unit_id, address_line1, postal_code, city,
    latitude, longitude, elevation_m, river_km, river_bank,
    geocode_source, geocode_accuracy, created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    au.unit_id,
    'Slovenska cesta 50',
    '1000',
    'Ljubljana',
    46.056946,
    14.505751,
    295,
    950.0,
    'L',
    'manual',
    'rooftop',
    NOW(), NOW()
FROM core.admin_unit au
JOIN core.country c ON au.country_code = c.country_code
WHERE c.country_code = 'SI' AND au.admin_level = 'country'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Sarajevo, Bosna i Hercegovina
INSERT INTO core.location (
    location_id, admin_unit_id, address_line1, postal_code, city,
    latitude, longitude, elevation_m, river_km, river_bank,
    geocode_source, geocode_accuracy, created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    au.unit_id,
    'Obala Kulina bana 4',
    '71000',
    'Sarajevo',
    43.856430,
    18.413029,
    500,
    350.0,
    'R',
    'manual',
    'rooftop',
    NOW(), NOW()
FROM core.admin_unit au
JOIN core.country c ON au.country_code = c.country_code
WHERE c.country_code = 'BA' AND au.admin_level = 'country'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Beograd, Srbija
INSERT INTO core.location (
    location_id, admin_unit_id, address_line1, postal_code, city,
    latitude, longitude, elevation_m, river_km, river_bank,
    geocode_source, geocode_accuracy, created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    au.unit_id,
    'Kej oslobođenja 1',
    '11000',
    'Beograd',
    44.816667,
    20.466667,
    117,
    100.0,
    'R',
    'manual',
    'rooftop',
    NOW(), NOW()
FROM core.admin_unit au
JOIN core.country c ON au.country_code = c.country_code
WHERE c.country_code = 'RS' AND au.admin_level = 'country'
LIMIT 1
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 2) Dodatni smještaji
-- ============================================================================

-- Hotel u Ljubljani
INSERT INTO tourism.accommodation (
    accommodation_id, location_id, kstss_code, national_id,
    name, name_en, category_stars, chain_brand, owner_type,
    operator_name, year_established, total_rooms, total_beds, extra_beds,
    seasonal_operation, bike_friendly, eco_certified, accessibility_level,
    website_url, email, phone, status, data_source, last_verified_date,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'A1.1.2',
    'SI-ACCOM-0001',
    'Hotel Sava Ljubljana',
    'Hotel Sava Ljubljana',
    4,
    NULL,
    'private',
    'Sava Hotels d.o.o.',
    2010,
    85,
    170,
    25,
    FALSE,
    TRUE,
    TRUE,
    'partial',
    'https://www.hotelsava.si',
    'info@hotelsava.si',
    '+386 1 433 8000',
    'active',
    'extended_seed',
    CURRENT_DATE,
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Ljubljana'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Hotel u Sarajevu
INSERT INTO tourism.accommodation (
    accommodation_id, location_id, kstss_code, national_id,
    name, name_en, category_stars, chain_brand, owner_type,
    operator_name, year_established, total_rooms, total_beds, extra_beds,
    seasonal_operation, bike_friendly, eco_certified, accessibility_level,
    website_url, email, phone, status, data_source, last_verified_date,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'A1.1.1',
    'BA-ACCOM-0001',
    'Hotel Sava Centar',
    'Hotel Sava Center',
    5,
    NULL,
    'public_private',
    'Sava Invest d.o.o.',
    2018,
    150,
    300,
    50,
    FALSE,
    TRUE,
    FALSE,
    'full',
    'https://www.hotelsavacentar.ba',
    'info@hotelsavacentar.ba',
    '+387 33 123 456',
    'active',
    'extended_seed',
    CURRENT_DATE,
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Sarajevo'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Hotel u Beogradu
INSERT INTO tourism.accommodation (
    accommodation_id, location_id, kstss_code, national_id,
    name, name_en, category_stars, chain_brand, owner_type,
    operator_name, year_established, total_rooms, total_beds, extra_beds,
    seasonal_operation, bike_friendly, eco_certified, accessibility_level,
    website_url, email, phone, status, data_source, last_verified_date,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'A1.1.2',
    'RS-ACCOM-0001',
    'Hotel Sava Beograd',
    'Hotel Sava Belgrade',
    4,
    NULL,
    'private',
    'Sava Hotels d.o.o.',
    2012,
    100,
    200,
    30,
    FALSE,
    TRUE,
    TRUE,
    'full',
    'https://www.hotelsava.rs',
    'info@hotelsava.rs',
    '+381 11 123 4567',
    'active',
    'extended_seed',
    CURRENT_DATE,
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Beograd'
LIMIT 1
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 3) Statistike za nove smještaje (Q2 2025)
-- ============================================================================

-- Ljubljana - svibanj 2025
INSERT INTO tourism.accommodation_stats (
    stats_id, accommodation_id, year, month,
    arrivals_domestic, arrivals_foreign, nights_domestic, nights_foreign,
    available_bed_nights, occupancy_rate_beds, occupancy_rate_rooms,
    avg_length_of_stay, revenue_total, revenue_eur, adr, revpar,
    data_quality, source_system
)
SELECT
    uuid_generate_v4(),
    a.accommodation_id,
    2025, 5,
    400, 600, 1200, 2100,
    170 * 31, 75.0, 80.0, 2.8,
    180000.00, 180000.00, 110.00, 88.00,
    'validated', 'extended_seed'
FROM tourism.accommodation a
WHERE a.name = 'Hotel Sava Ljubljana'
ON CONFLICT DO NOTHING;

-- Sarajevo - lipanj 2025
INSERT INTO tourism.accommodation_stats (
    stats_id, accommodation_id, year, month,
    arrivals_domestic, arrivals_foreign, nights_domestic, nights_foreign,
    available_bed_nights, occupancy_rate_beds, occupancy_rate_rooms,
    avg_length_of_stay, revenue_total, revenue_eur, adr, revpar,
    data_quality, source_system
)
SELECT
    uuid_generate_v4(),
    a.accommodation_id,
    2025, 6,
    800, 1200, 2500, 4200,
    300 * 30, 85.0, 88.0, 3.2,
    450000.00, 450000.00, 140.00, 119.00,
    'validated', 'extended_seed'
FROM tourism.accommodation a
WHERE a.name = 'Hotel Sava Centar'
ON CONFLICT DO NOTHING;

-- Beograd - kolovoz 2025
INSERT INTO tourism.accommodation_stats (
    stats_id, accommodation_id, year, month,
    arrivals_domestic, arrivals_foreign, nights_domestic, nights_foreign,
    available_bed_nights, occupancy_rate_beds, occupancy_rate_rooms,
    avg_length_of_stay, revenue_total, revenue_eur, adr, revpar,
    data_quality, source_system
)
SELECT
    uuid_generate_v4(),
    a.accommodation_id,
    2025, 8,
    550, 750, 1650, 2600,
    200 * 31, 78.0, 82.0, 3.1,
    280000.00, 280000.00, 115.00, 89.70,
    'validated', 'extended_seed'
FROM tourism.accommodation a
WHERE a.name = 'Hotel Sava Beograd'
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 4) Dodatne marine
-- ============================================================================

-- Marina Ljubljana
INSERT INTO nautical.marina (
    marina_id, location_id, kstss_code, name, marina_type,
    river_km, river_bank, total_berths, berths_visitors, berths_permanent,
    max_boat_length_m, max_draft_m, has_fuel_station, has_electricity,
    has_water, has_wifi, has_repair_service, vhf_channel,
    operating_season, status, created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'E1.1.1',
    'Marina Ljubljana',
    'full_service',
    950.0, 'L',
    60, 25, 35,
    20.0, 2.0,
    TRUE, TRUE, TRUE, TRUE, TRUE,
    '16',
    'May-October',
    'active',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Ljubljana'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Marina Beograd
INSERT INTO nautical.marina (
    marina_id, location_id, kstss_code, name, marina_type,
    river_km, river_bank, total_berths, berths_visitors, berths_permanent,
    max_boat_length_m, max_draft_m, has_fuel_station, has_electricity,
    has_water, has_wifi, has_repair_service, vhf_channel,
    operating_season, status, created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'E1.1.1',
    'Marina Beograd',
    'full_service',
    100.0, 'R',
    120, 50, 70,
    30.0, 3.0,
    TRUE, TRUE, TRUE, TRUE, TRUE,
    '16',
    'April-November',
    'active',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Beograd'
LIMIT 1
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 5) Dodatne atrakcije
-- ============================================================================

-- Ljubljana
INSERT INTO tourism.attraction (
    attraction_id, location_id, kstss_code, name, description,
    opening_hours, entrance_fee, status, data_quality,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'A1.1.1',
    'Sava River Heritage Center',
    'Centar baštine rijeke Save s edukativnim programima.',
    '10:00-18:00',
    8.00,
    'active',
    'validated',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Ljubljana'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Sarajevo
INSERT INTO tourism.attraction (
    attraction_id, location_id, kstss_code, name, description,
    opening_hours, entrance_fee, status, data_quality,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'A1.1.1',
    'Bosanska kuća Save',
    'Tradicionalna bosanska kuća uz rijeku Savu.',
    '09:00-17:00',
    6.00,
    'active',
    'validated',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Sarajevo'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Beograd
INSERT INTO tourism.attraction (
    attraction_id, location_id, kstss_code, name, description,
    opening_hours, entrance_fee, status, data_quality,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'A1.1.1',
    'Muzej plovidbe na Savi',
    'Muzej istorije plovidbe i trgovine na rijeci Savi.',
    '10:00-19:00',
    10.00,
    'active',
    'validated',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Beograd'
LIMIT 1
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 6) Dodatni eventi
-- ============================================================================

-- Ljubljana - EkoSava
INSERT INTO tourism.event (
    event_id, location_id, name, description, event_type,
    start_date, end_date, expected_visitors, status,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'EkoSava Ljubljana',
    'Međunarodni ekološki festival posvećen očuvanju rijeke Save.',
    'cultural',
    DATE '2025-05-10',
    DATE '2025-05-15',
    8000,
    'active',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Ljubljana'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Sarajevo - Sava Sports Cup
INSERT INTO tourism.event (
    event_id, location_id, name, description, event_type,
    start_date, end_date, expected_visitors, status,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'Sava Sports Cup',
    'Međunarodne sportske igre uz rijeku Savu.',
    'sports',
    DATE '2025-07-01',
    DATE '2025-07-07',
    12000,
    'active',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Sarajevo'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Beograd - Sava Music Fest
INSERT INTO tourism.event (
    event_id, location_id, name, description, event_type,
    start_date, end_date, expected_visitors, status,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'Sava Music Fest',
    'Godišnji muzički festival na obalama Save.',
    'festival',
    DATE '2025-08-20',
    DATE '2025-08-25',
    15000,
    'active',
    NOW(), NOW()
FROM core.location l
WHERE l.city = 'Beograd'
LIMIT 1
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 7) Dodatne biciklističke rute
-- ============================================================================

-- Lokalna ruta: Zagreb Loop
INSERT INTO cycling.route (
    route_id, kstss_code, route_code, name, name_en, route_type,
    eurovelo_number, total_length_km, sava_basin_length_km,
    difficulty_level, surface_type_primary, surface_paved_pct,
    elevation_gain_m, elevation_loss_m, countries_crossed,
    gpx_file_url, geometry, signage_status, status,
    created_at, updated_at
)
VALUES (
    uuid_generate_v4(),
    'E2.1.1',
    'ZG-LOOP',
    'Zagreb Sava Loop',
    'Zagreb Sava Loop',
    'local',
    NULL,
    45.00,
    45.00,
    'easy',
    'paved',
    95.00,
    150,
    150,
    ARRAY['HR'],
    'https://www.savacycling.com/zg-loop.gpx',
    ST_SetSRID(ST_GeomFromText('LINESTRING(15.95 45.80, 16.00 45.78, 15.98 45.82, 15.95 45.80)'), 4326),
    'signposted',
    'signposted',
    NOW(), NOW()
)
ON CONFLICT DO NOTHING;

-- Regionalna ruta: Ljubljana-Zagreb
INSERT INTO cycling.route (
    route_id, kstss_code, route_code, name, name_en, route_type,
    eurovelo_number, total_length_km, sava_basin_length_km,
    difficulty_level, surface_type_primary, surface_paved_pct,
    elevation_gain_m, elevation_loss_m, countries_crossed,
    gpx_file_url, geometry, signage_status, status,
    created_at, updated_at
)
VALUES (
    uuid_generate_v4(),
    'E2.1.1',
    'LJ-ZG',
    'Ljubljana-Zagreb Sava Trail',
    'Ljubljana-Zagreb Sava Trail',
    'regional',
    NULL,
    180.00,
    180.00,
    'moderate',
    'mixed',
    70.00,
    800,
    850,
    ARRAY['SI','HR'],
    'https://www.savacycling.com/lj-zg.gpx',
    ST_SetSRID(ST_GeomFromText('LINESTRING(14.51 46.06, 15.20 45.90, 15.95 45.80)'), 4326),
    'signposted',
    'signposted',
    NOW(), NOW()
)
ON CONFLICT DO NOTHING;

COMMIT;

-- ============================================================================
-- Verifikacija proširenog seeda
-- ============================================================================

SELECT 'Extended seed completed!' AS status;

SELECT 'Locations' AS entity, COUNT(*) AS total FROM core.location
UNION ALL
SELECT 'Accommodations', COUNT(*) FROM tourism.accommodation
UNION ALL
SELECT 'Accommodation Stats', COUNT(*) FROM tourism.accommodation_stats
UNION ALL
SELECT 'Attractions', COUNT(*) FROM tourism.attraction
UNION ALL
SELECT 'Events', COUNT(*) FROM tourism.event
UNION ALL
SELECT 'Marinas', COUNT(*) FROM nautical.marina
UNION ALL
SELECT 'Cycling Routes', COUNT(*) FROM cycling.route;
