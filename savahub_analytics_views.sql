-- savahub_analytics_views.sql
-- Dodatni analitički view‑ovi za SavaHub bazu
-- Pokreni nakon što je shema i seed u mjestu

BEGIN;

-- ============================================================================
-- 1) TOURISM ANALYTICS
-- ============================================================================

-- --------------------------------------------------------------------------
-- v_tourism_performance_monthly: Mjesečne performanse po državi
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_tourism_performance_monthly AS
SELECT
    c.country_code,
    c.name_en AS country_name,
    s.year,
    s.month,
    COUNT(DISTINCT a.accommodation_id) AS active_accommodations,
    SUM(s.arrivals_total) AS total_arrivals,
    SUM(s.nights_total) AS total_nights,
    ROUND(AVG(s.occupancy_rate_beds), 2) AS avg_occupancy_rate,
    ROUND(AVG(s.avg_length_of_stay), 2) AS avg_stay_duration,
    SUM(s.revenue_eur) AS total_revenue_eur,
    ROUND(AVG(s.adr), 2) AS avg_daily_rate,
    ROUND(AVG(s.revpar), 2) AS avg_revenue_per_room
FROM tourism.accommodation a
JOIN core.location l ON a.location_id = l.location_id
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
JOIN tourism.accommodation_stats s ON s.accommodation_id = a.accommodation_id
WHERE a.status = 'active'
GROUP BY c.country_code, c.name_en, s.year, s.month
ORDER BY s.year DESC, s.month DESC, c.country_code;

COMMENT ON VIEW tourism.v_tourism_performance_monthly IS 
'Mjesečne performanse turističkog smještaja po državi: dolasci, noćenja, popunjenost, prihodi';

-- --------------------------------------------------------------------------
-- v_accommodation_capacity_by_country: Kapaciteti smještaja
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_accommodation_capacity_by_country AS
SELECT
    c.country_code,
    c.name_en AS country_name,
    COUNT(a.accommodation_id) AS total_properties,
    SUM(a.total_rooms) AS total_rooms,
    SUM(a.total_beds) AS total_beds,
    SUM(a.total_capacity) AS total_capacity,
    ROUND(AVG(a.category_stars), 2) AS avg_star_rating,
    COUNT(*) FILTER (WHERE a.bike_friendly = TRUE) AS bike_friendly_count,
    COUNT(*) FILTER (WHERE a.eco_certified = TRUE) AS eco_certified_count,
    COUNT(*) FILTER (WHERE a.seasonal_operation = TRUE) AS seasonal_count,
    COUNT(*) FILTER (WHERE a.status = 'active') AS active_count,
    COUNT(*) FILTER (WHERE a.status = 'temporarily_closed') AS temp_closed_count
FROM tourism.accommodation a
JOIN core.location l ON a.location_id = l.location_id
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
GROUP BY c.country_code, c.name_en
ORDER BY total_capacity DESC;

COMMENT ON VIEW tourism.v_accommodation_capacity_by_country IS
'Pregled kapaciteta smještaja po državi: broj objekata, soba, kreveta, certifikacije';

-- --------------------------------------------------------------------------
-- v_top_accommodations: Top 20 smještaja po prihodima
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_top_accommodations AS
SELECT
    a.accommodation_id,
    a.name,
    c.country_code,
    c.name_en AS country_name,
    l.city,
    a.category_stars,
    a.total_rooms,
    a.total_capacity,
    COUNT(DISTINCT CONCAT(s.year, '-', s.month)) AS months_reported,
    SUM(s.arrivals_total) AS total_arrivals,
    SUM(s.nights_total) AS total_nights,
    ROUND(AVG(s.occupancy_rate_beds), 2) AS avg_occupancy,
    SUM(s.revenue_eur) AS total_revenue_eur,
    ROUND(AVG(s.adr), 2) AS avg_daily_rate
FROM tourism.accommodation a
JOIN core.location l ON a.location_id = l.location_id
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
LEFT JOIN tourism.accommodation_stats s ON s.accommodation_id = a.accommodation_id
WHERE a.status = 'active'
GROUP BY a.accommodation_id, a.name, c.country_code, c.name_en, l.city,
         a.category_stars, a.total_rooms, a.total_capacity
ORDER BY total_revenue_eur DESC NULLS LAST
LIMIT 20;

COMMENT ON VIEW tourism.v_top_accommodations IS
'Top 20 smještaja po ukupnim prihodima s ključnim metrikama';

-- --------------------------------------------------------------------------
-- v_seasonal_trends: Sezonski trendovi po mjesecima
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_seasonal_trends AS
SELECT
    s.month,
    TO_CHAR(TO_DATE(s.month::text, 'MM'), 'Month') AS month_name,
    COUNT(DISTINCT s.accommodation_id) AS properties_reporting,
    SUM(s.arrivals_total) AS total_arrivals,
    SUM(s.nights_total) AS total_nights,
    ROUND(AVG(s.occupancy_rate_beds), 2) AS avg_occupancy,
    ROUND(AVG(s.avg_length_of_stay), 2) AS avg_stay,
    SUM(s.revenue_eur) AS total_revenue_eur
FROM tourism.accommodation_stats s
GROUP BY s.month
ORDER BY s.month;

COMMENT ON VIEW tourism.v_seasonal_trends IS
'Sezonski trendovi: agregirane performanse po mjesecima (sve godine i države)';

-- --------------------------------------------------------------------------
-- v_attractions_summary: Pregled atrakcija po državi i tipu
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_attractions_summary AS
SELECT
    c.country_code,
    c.name_en AS country_name,
    COUNT(a.attraction_id) AS total_attractions,
    COUNT(*) FILTER (WHERE a.status = 'active') AS active_attractions,
    ROUND(AVG(a.entrance_fee), 2) AS avg_entrance_fee,
    MIN(a.entrance_fee) AS min_entrance_fee,
    MAX(a.entrance_fee) AS max_entrance_fee
FROM tourism.attraction a
JOIN core.location l ON a.location_id = l.location_id
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
GROUP BY c.country_code, c.name_en
ORDER BY total_attractions DESC;

COMMENT ON VIEW tourism.v_attractions_summary IS
'Sažetak atrakcija po državi: broj, status, ulaznice';

-- --------------------------------------------------------------------------
-- v_events_calendar: Kalendar događaja
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_events_calendar AS
SELECT
    e.event_id,
    e.name,
    e.event_type,
    c.country_code,
    c.name_en AS country_name,
    l.city,
    e.start_date,
    e.end_date,
    (e.end_date - e.start_date + 1) AS duration_days,
    e.expected_visitors,
    e.status,
    CASE
        WHEN e.start_date > CURRENT_DATE THEN 'Upcoming'
        WHEN e.end_date < CURRENT_DATE THEN 'Past'
        ELSE 'Ongoing'
    END AS event_status
FROM tourism.event e
JOIN core.location l ON e.location_id = l.location_id
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
ORDER BY e.start_date, c.country_code;

COMMENT ON VIEW tourism.v_events_calendar IS
'Kalendar svih događaja s lokacijom, trajanjem i statusom';

-- ============================================================================
-- 2) NAUTICAL ANALYTICS
-- ============================================================================

-- --------------------------------------------------------------------------
-- v_marina_capacity_summary: Pregled kapaciteta marina
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW nautical.v_marina_capacity_summary AS
SELECT
    c.country_code,
    c.name_en AS country_name,
    COUNT(m.marina_id) AS total_marinas,
    SUM(m.total_berths) AS total_berths,
    SUM(m.berths_visitors) AS total_visitor_berths,
    SUM(m.berths_permanent) AS total_permanent_berths,
    ROUND(AVG(m.max_boat_length_m), 2) AS avg_max_boat_length,
    ROUND(AVG(m.max_draft_m), 2) AS avg_max_draft,
    COUNT(*) FILTER (WHERE m.has_fuel_station = TRUE) AS marinas_with_fuel,
    COUNT(*) FILTER (WHERE m.has_repair_service = TRUE) AS marinas_with_repair,
    COUNT(*) FILTER (WHERE m.status = 'active') AS active_marinas
FROM nautical.marina m
JOIN core.location l ON m.location_id = l.location_id
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
GROUP BY c.country_code, c.name_en
ORDER BY total_berths DESC;

COMMENT ON VIEW nautical.v_marina_capacity_summary IS
'Sažetak kapaciteta marina po državi: vezovi, usluge, infrastruktura';

-- --------------------------------------------------------------------------
-- v_marinas_by_river_section: Marine po dionicama rijeke
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW nautical.v_marinas_by_river_section AS
SELECT
    CASE
        WHEN m.river_km >= 900 THEN 'Upper Sava (900+ km)'
        WHEN m.river_km >= 600 THEN 'Middle Sava (600-900 km)'
        WHEN m.river_km >= 300 THEN 'Lower Middle (300-600 km)'
        ELSE 'Lower Sava (0-300 km)'
    END AS river_section,
    COUNT(m.marina_id) AS marina_count,
    SUM(m.total_berths) AS total_berths,
    ARRAY_AGG(DISTINCT c.country_code ORDER BY c.country_code) AS countries,
    MIN(m.river_km) AS min_river_km,
    MAX(m.river_km) AS max_river_km
FROM nautical.marina m
JOIN core.location l ON m.location_id = l.location_id
JOIN core.admin_unit au ON l.admin_unit_id = au.unit_id
JOIN core.country c ON au.country_code = c.country_code
WHERE m.status = 'active'
GROUP BY river_section
ORDER BY MIN(m.river_km) DESC;

COMMENT ON VIEW nautical.v_marinas_by_river_section IS
'Raspodjela marina po dionicama rijeke Save (gornji, srednji, donji tok)';

-- ============================================================================
-- 3) CYCLING ANALYTICS
-- ============================================================================

-- --------------------------------------------------------------------------
-- v_cycling_routes_overview: Pregled biciklističkih ruta
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW cycling.v_cycling_routes_overview AS
SELECT
    r.route_id,
    r.route_code,
    r.name,
    r.route_type,
    r.difficulty_level,
    r.total_length_km,
    r.sava_basin_length_km,
    r.surface_type_primary,
    r.surface_paved_pct,
    r.elevation_gain_m,
    r.elevation_loss_m,
    ARRAY_LENGTH(r.countries_crossed, 1) AS countries_count,
    r.countries_crossed,
    r.status,
    CASE
        WHEN r.eurovelo_number IS NOT NULL THEN 'EuroVelo ' || r.eurovelo_number
        ELSE 'Local/Regional'
    END AS route_classification
FROM cycling.route r
ORDER BY r.total_length_km DESC;

COMMENT ON VIEW cycling.v_cycling_routes_overview IS
'Pregled svih biciklističkih ruta s ključnim karakteristikama';

-- --------------------------------------------------------------------------
-- v_cycling_infrastructure_by_country: Biciklistička infrastruktura
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW cycling.v_cycling_infrastructure_by_country AS
SELECT
    UNNEST(r.countries_crossed) AS country_code,
    COUNT(DISTINCT r.route_id) AS routes_passing,
    SUM(r.total_length_km) AS total_route_km,
    ROUND(AVG(r.surface_paved_pct), 2) AS avg_paved_pct,
    COUNT(*) FILTER (WHERE r.difficulty_level = 'easy') AS easy_routes,
    COUNT(*) FILTER (WHERE r.difficulty_level = 'moderate') AS moderate_routes,
    COUNT(*) FILTER (WHERE r.difficulty_level = 'difficult') AS difficult_routes,
    COUNT(*) FILTER (WHERE r.status = 'signposted') AS signposted_routes
FROM cycling.route r
GROUP BY country_code
ORDER BY total_route_km DESC;

COMMENT ON VIEW cycling.v_cycling_infrastructure_by_country IS
'Biciklistička infrastruktura po državi: km ruta, težina, stanje';

-- ============================================================================
-- 4) CROSS-DOMAIN ANALYTICS
-- ============================================================================

-- --------------------------------------------------------------------------
-- v_sava_basin_tourism_index: Indeks turističke razvijenosti po državi
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_sava_basin_tourism_index AS
SELECT
    c.country_code,
    c.name_en AS country_name,
    -- Smještaj
    COUNT(DISTINCT a.accommodation_id) AS accommodations,
    COALESCE(SUM(a.total_capacity), 0) AS accommodation_capacity,
    -- Atrakcije
    COUNT(DISTINCT attr.attraction_id) AS attractions,
    -- Eventi
    COUNT(DISTINCT e.event_id) AS events,
    COALESCE(SUM(e.expected_visitors), 0) AS event_visitors_expected,
    -- Marine
    COUNT(DISTINCT m.marina_id) AS marinas,
    COALESCE(SUM(m.total_berths), 0) AS marina_berths,
    -- Biciklizam
    (SELECT COUNT(DISTINCT r.route_id)
     FROM cycling.route r
     WHERE c.country_code = ANY(r.countries_crossed)) AS cycling_routes,
    -- Kompozitni indeks (jednostavna weighted suma)
    (
        COUNT(DISTINCT a.accommodation_id) * 10 +
        COALESCE(SUM(a.total_capacity), 0) / 10 +
        COUNT(DISTINCT attr.attraction_id) * 5 +
        COUNT(DISTINCT e.event_id) * 3 +
        COUNT(DISTINCT m.marina_id) * 8 +
        COALESCE(SUM(m.total_berths), 0) / 5
    )::INTEGER AS tourism_index_score
FROM core.country c
LEFT JOIN core.admin_unit au ON au.country_code = c.country_code
LEFT JOIN core.location l ON l.admin_unit_id = au.unit_id
LEFT JOIN tourism.accommodation a ON a.location_id = l.location_id AND a.status = 'active'
LEFT JOIN tourism.attraction attr ON attr.location_id = l.location_id AND attr.status = 'active'
LEFT JOIN tourism.event e ON e.location_id = l.location_id AND e.status = 'active'
LEFT JOIN nautical.marina m ON m.location_id = l.location_id AND m.status = 'active'
WHERE c.is_sava_country = TRUE
GROUP BY c.country_code, c.name_en
ORDER BY tourism_index_score DESC;

COMMENT ON VIEW tourism.v_sava_basin_tourism_index IS
'Indeks turističke razvijenosti po državi: kompozitna metrika svih kategorija';

-- --------------------------------------------------------------------------
-- v_distance_to_sava_analysis: Analiza udaljenosti objekata od Save
-- --------------------------------------------------------------------------
CREATE OR REPLACE VIEW tourism.v_distance_to_sava_analysis AS
SELECT
    'Accommodation' AS object_type,
    COUNT(*) AS total_objects,
    ROUND(AVG(l.distance_to_sava_km), 2) AS avg_distance_km,
    ROUND(MIN(l.distance_to_sava_km), 2) AS min_distance_km,
    ROUND(MAX(l.distance_to_sava_km), 2) AS max_distance_km,
    COUNT(*) FILTER (WHERE l.distance_to_sava_km <= 1) AS within_1km,
    COUNT(*) FILTER (WHERE l.distance_to_sava_km <= 5) AS within_5km,
    COUNT(*) FILTER (WHERE l.distance_to_sava_km > 5) AS beyond_5km
FROM tourism.accommodation a
JOIN core.location l ON a.location_id = l.location_id
WHERE a.status = 'active'

UNION ALL

SELECT
    'Attraction',
    COUNT(*),
    ROUND(AVG(l.distance_to_sava_km), 2),
    ROUND(MIN(l.distance_to_sava_km), 2),
    ROUND(MAX(l.distance_to_sava_km), 2),
    COUNT(*) FILTER (WHERE l.distance_to_sava_km <= 1),
    COUNT(*) FILTER (WHERE l.distance_to_sava_km <= 5),
    COUNT(*) FILTER (WHERE l.distance_to_sava_km > 5)
FROM tourism.attraction attr
JOIN core.location l ON attr.location_id = l.location_id
WHERE attr.status = 'active'

UNION ALL

SELECT
    'Marina',
    COUNT(*),
    ROUND(AVG(l.distance_to_sava_km), 2),
    ROUND(MIN(l.distance_to_sava_km), 2),
    ROUND(MAX(l.distance_to_sava_km), 2),
    COUNT(*) FILTER (WHERE l.distance_to_sava_km <= 1),
    COUNT(*) FILTER (WHERE l.distance_to_sava_km <= 5),
    COUNT(*) FILTER (WHERE l.distance_to_sava_km > 5)
FROM nautical.marina m
JOIN core.location l ON m.location_id = l.location_id
WHERE m.status = 'active'

ORDER BY object_type;

COMMENT ON VIEW tourism.v_distance_to_sava_analysis IS
'Analiza udaljenosti turističkih objekata od rijeke Save';

COMMIT;

-- ============================================================================
-- Verifikacija view‑ova
-- ============================================================================

SELECT 'Analytics views created successfully!' AS status;

SELECT
    schemaname,
    viewname,
    COALESCE(obj_description((schemaname || '.' || viewname)::regclass), 'No description') AS description
FROM pg_views
WHERE schemaname IN ('tourism', 'nautical', 'cycling')
  AND viewname LIKE 'v_%'
ORDER BY schemaname, viewname;
