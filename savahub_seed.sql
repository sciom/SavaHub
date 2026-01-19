-- SavaHub initial seed data and helpers
-- Run this after savahub_schema.sql has been executed

BEGIN;

-- ============================================================================
-- 1) SBTCS classification minimal seed (domains + top-level categories)
-- ============================================================================

-- Domains A-E (Accommodation, Attractions, Transport, Services, Infrastructure)
INSERT INTO reference.sbtcs_domain (domain_code, name_en, description) VALUES
    ('A', 'Accommodation', 'Accommodation establishments that provide overnight stays'),
    ('B', 'Attractions and Activities', 'Tourism attractions and visitor activities'),
    ('C', 'Transport', 'Transport services related to tourism'),
    ('D', 'Supporting Services', 'Business and support services for tourism'),
    ('E', 'Tourism Infrastructure', 'Physical infrastructure that supports tourism movements')
ON CONFLICT (domain_code) DO NOTHING;

-- Top-level categories for Domain A (from documentation)
INSERT INTO reference.sbtcs_category (category_code, domain_code, name_en, description) VALUES
    ('A1', 'A', 'Hotels and similar establishments', 'Hotels, aparthotels, motels, guesthouses, boutique hotels'),
    ('A2', 'A', 'Holiday and short-stay accommodation', 'Apartments, holiday homes, rooms, agritourism, rural tourism'),
    ('A3', 'A', 'Camping and caravanning', 'Campsites, glamping, camp parks, camper rest areas'),
    ('A4', 'A', 'Specialized accommodation', 'Vessels, hostels, mountain lodges, hunting/fishing lodges, health, congress')
ON CONFLICT (category_code) DO NOTHING;

-- Top-level categories for Domain B (from documentation)
INSERT INTO reference.sbtcs_category (category_code, domain_code, name_en, description) VALUES
    ('B1', 'B', 'Natural attractions', 'Protected areas, wetlands, river sections, geological features, flora and fauna'),
    ('B2', 'B', 'Cultural attractions', 'Cultural heritage, museums and galleries, intangible heritage'),
    ('B3', 'B', 'Recreational activities', 'Water activities, cycling, hiking, nature watching, hunting, golf, horse riding'),
    ('B4', 'B', 'Events', 'Cultural, sports, gastro, traditional, business events')
ON CONFLICT (category_code) DO NOTHING;

-- Top-level categories for Domain E (from documentation)
INSERT INTO reference.sbtcs_category (category_code, domain_code, name_en, description) VALUES
    ('E1', 'E', 'Nautical infrastructure', 'Marinas, docks, anchorages, waterway, auxiliary facilities'),
    ('E2', 'E', 'Cycling infrastructure', 'Cycling trails, cycling hubs, signage'),
    ('E3', 'E', 'Pedestrian infrastructure', 'Walking trails, rest areas'),
    ('E4', 'E', 'General tourism infrastructure', 'Parking, sanitary facilities, information infrastructure')
ON CONFLICT (category_code) DO NOTHING;

-- Minimal example subcategories for documentation/testing purposes
INSERT INTO reference.sbtcs_subcategory (subcategory_code, category_code, name_en, description) VALUES
    ('A1.1', 'A1', 'Hotels', 'Hotel establishments'),
    ('A1.2', 'A1', 'Aparthotels', 'Hotel-type establishments with apartment units'),
    ('E1.1', 'E1', 'Marinas', 'Full-service marinas'),
    ('E2.1', 'E2', 'Cycling trails', 'Long-distance and regional cycling routes')
ON CONFLICT (subcategory_code) DO NOTHING;

-- Minimal example classes for documentation/testing
INSERT INTO reference.sbtcs_class (class_code, subcategory_code, domain_code, name_en, description) VALUES
    ('A1.1.1', 'A1.1', 'A', 'Luxury hotels (5*)', 'High-end hotels with 5-star rating'),
    ('A1.1.2', 'A1.1', 'A', 'Standard hotels (3-4*)', 'Mid-range hotels'),
    ('E1.1.1', 'E1.1', 'E', 'River marinas', 'Marinas along the Sava River'),
    ('E2.1.1', 'E2.1', 'E', 'EuroVelo routes', 'Cycling routes that are part of EuroVelo network')
ON CONFLICT (class_code) DO NOTHING;

-- ============================================================================
-- 2) Core reference data: example countries and minimal admin units
-- ============================================================================

INSERT INTO core.country (
    country_code, country_code3, numeric_code, name_hr, name_en, name_local,
    capital_city, currency_code, phone_prefix,
    is_sava_country, is_eu_member,
    geometry, created_at, updated_at
) VALUES
    ('SI', 'SVN', 705, 'Slovenija', 'Slovenia', 'Slovenija', 'Ljubljana', 'EUR', '+386', TRUE, TRUE, NULL, NOW(), NOW()),
    ('HR', 'HRV', 191, 'Hrvatska', 'Croatia', 'Hrvatska', 'Zagreb', 'EUR', '+385', TRUE, TRUE, NULL, NOW(), NOW()),
    ('BA', 'BIH', 70,  'Bosna i Hercegovina', 'Bosnia and Herzegovina', 'Bosna i Hercegovina', 'Sarajevo', 'BAM', '+387', TRUE, FALSE, NULL, NOW(), NOW()),
    ('RS', 'SRB', 688, 'Srbija', 'Serbia', 'Србија', 'Beograd', 'RSD', '+381', TRUE, FALSE, NULL, NOW(), NOW())
ON CONFLICT (country_code) DO NOTHING;

-- Example admin units (very simplified, just one per country)
INSERT INTO core.admin_unit (
    unit_id, country_code, parent_unit_id, admin_level, nuts_code, national_code,
    name_local, name_en, in_sava_basin, basin_coverage_pct, area_km2, population,
    population_year, geometry, centroid, valid_from, valid_to, is_active,
    created_at, updated_at
) VALUES
    (uuid_generate_v4(), 'SI', NULL, 'country', NULL, 'SI-ALL',
     'Slovenija (Sava Basin)', 'Slovenia (Sava Basin)', TRUE, 100.0, NULL, NULL,
     NULL, NULL, NULL, CURRENT_DATE, NULL, TRUE, NOW(), NOW()),
    (uuid_generate_v4(), 'HR', NULL, 'country', NULL, 'HR-ALL',
     'Hrvatska (Sliv Save)', 'Croatia (Sava Basin)', TRUE, 100.0, NULL, NULL,
     NULL, NULL, NULL, CURRENT_DATE, NULL, TRUE, NOW(), NOW()),
    (uuid_generate_v4(), 'BA', NULL, 'country', NULL, 'BA-ALL',
     'Bosna i Hercegovina (Sliv Save)', 'Bosnia and Herzegovina (Sava Basin)', TRUE, 100.0, NULL, NULL,
     NULL, NULL, NULL, CURRENT_DATE, NULL, TRUE, NOW(), NOW()),
    (uuid_generate_v4(), 'RS', NULL, 'country', NULL, 'RS-ALL',
     'Srbija (Sliv Save)', 'Serbia (Sava Basin)', TRUE, 100.0, NULL, NULL,
     NULL, NULL, NULL, CURRENT_DATE, NULL, TRUE, NOW(), NOW())
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 3) Example Sava River reference line (placeholder geometry)
-- ============================================================================

-- NOTE: This uses a simple placeholder LINESTRING; replace with real geometry
INSERT INTO core.sava_river_reference (
    segment_id, river_km_from, river_km_to, geometry, created_at, updated_at
) VALUES (
    uuid_generate_v4(), 0.0, 1000.0,
    ST_SetSRID(ST_GeomFromText('LINESTRING(15.0 46.0, 20.0 44.5)'), 4326),
    NOW(), NOW()
) ON CONFLICT DO NOTHING;

-- ============================================================================
-- 4) Create initial monthly partitions for vessel_position and counter_reading
-- ============================================================================

-- Example: create partitions for Jan–Mar 2025
SELECT core.create_monthly_partition('nautical', 'vessel_position', 2025, 1);
SELECT core.create_monthly_partition('nautical', 'vessel_position', 2025, 2);
SELECT core.create_monthly_partition('nautical', 'vessel_position', 2025, 3);

SELECT core.create_monthly_partition('cycling', 'counter_reading', 2025, 1);
SELECT core.create_monthly_partition('cycling', 'counter_reading', 2025, 2);
SELECT core.create_monthly_partition('cycling', 'counter_reading', 2025, 3);

-- ============================================================================
-- 5) Example domain data: accommodation, marina, cycling route
-- ============================================================================

-- Example location for all three objects (Zagreb area)
INSERT INTO core.location (
    location_id, admin_unit_id, address_line1, postal_code, city,
    latitude, longitude, elevation_m,
    river_km, river_bank, geocode_source, geocode_accuracy,
    created_at, updated_at
)
SELECT
    uuid_generate_v4() AS location_id,
    au.unit_id,
    'Savska cesta 1' AS address_line1,
    '10000' AS postal_code,
    'Zagreb' AS city,
    45.800000 AS latitude,
    15.950000 AS longitude,
    120 AS elevation_m,
    500.0 AS river_km,
    'R'::CHAR(1) AS river_bank,
    'manual' AS geocode_source,
    'rooftop' AS geocode_accuracy,
    NOW(), NOW()
FROM core.admin_unit au
JOIN core.country c ON au.country_code = c.country_code
WHERE c.country_code = 'HR'
  AND au.admin_level = 'country'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Example accommodation: 5* hotel in Zagreb classified as A1.1.1
INSERT INTO tourism.accommodation (
    accommodation_id, location_id, kstss_code, national_id,
    name, name_en, category_stars,
    chain_brand, owner_type, operator_name,
    year_established, total_rooms, total_beds, extra_beds,
    seasonal_operation, season_start_month, season_end_month,
    bike_friendly, eco_certified, accessibility_level,
    website_url, email, phone,
    status, data_source, last_verified_date,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'A1.1.1',
    'HR-ACCOM-0001',
    'Hotel SavaLux',
    'Hotel SavaLux',
    5,
    'Sava Hotels Group',
    'private',
    'SavaLux d.o.o.',
    2015,
    120,
    240,
    40,
    FALSE,
    NULL,
    NULL,
    TRUE,
    TRUE,
    'full',
    'https://www.savalux.example',
    'info@savalux.example',
    '+385 1 1234 567',
    'active',
    'seed_script',
    CURRENT_DATE,
    NOW(), NOW()
FROM core.location l
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
WHERE c.country_code = 'HR'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Example marina on Sava classified as E1.1.1
INSERT INTO nautical.marina (
    marina_id, location_id, kstss_code,
    name, marina_type, river_km, river_bank,
    total_berths, berths_visitors, berths_permanent,
    max_boat_length_m, max_draft_m,
    has_fuel_station, has_electricity, has_water, has_wifi, has_repair_service,
    vhf_channel, operating_season, status,
    created_at, updated_at
)
SELECT
    uuid_generate_v4(),
    l.location_id,
    'E1.1.1',
    'Marina Zagreb',
    'full_service',
    500.5,
    'R',
    80,
    30,
    50,
    25.0,
    2.5,
    TRUE,
    TRUE,
    TRUE,
    TRUE,
    FALSE,
    '16',
    'April-October',
    'active',
    NOW(), NOW()
FROM core.location l
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
WHERE c.country_code = 'HR'
LIMIT 1
ON CONFLICT DO NOTHING;

-- Example cycling route classified as E2.1.1 (EuroVelo)
INSERT INTO cycling.route (
    route_id, kstss_code, route_code,
    name, name_en, route_type, eurovelo_number,
    total_length_km, sava_basin_length_km,
    difficulty_level, surface_type_primary, surface_paved_pct,
    elevation_gain_m, elevation_loss_m,
    countries_crossed, gpx_file_url, geometry,
    signage_status, status,
    created_at, updated_at
)
VALUES (
    uuid_generate_v4(),
    'E2.1.1',
    'EV6-SAVA',
    'EuroVelo 6 - Sava section',
    'EuroVelo 6 - Sava section',
    'long_distance',
    6,
    500.00,
    350.00,
    'moderate',
    'paved',
    85.00,
    2000,
    2100,
    ARRAY['SI','HR','BA','RS'],
    'https://www.eurovelo.com/ev6_sava.gpx',
    ST_SetSRID(ST_GeomFromText('LINESTRING(13.5 46.0, 19.0 45.0)'), 4326),
    'signposted',
    'signposted',
    NOW(), NOW()
)
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 6) Demonstration SELECT queries (for manual testing)
-- ============================================================================

-- Example: accommodations by country
SELECT * FROM tourism.v_accommodation_by_country;

-- Example: monthly nights aggregated
SELECT * FROM tourism.v_monthly_nights LIMIT 10;

-- Example: overview of marinas
SELECT * FROM nautical.v_marina_overview;

-- Example: EuroVelo routes in Sava Basin
SELECT * FROM cycling.v_eurovelo_sava;

-- Example: daily traffic (will be empty until readings exist)
SELECT * FROM cycling.v_daily_traffic LIMIT 10;

COMMIT;
