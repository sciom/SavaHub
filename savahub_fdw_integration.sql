-- =====================================================================
-- SAVAHUB <-> SAVA_TOURISM_DB Integracija
-- =====================================================================
-- Ova skripta omogućava povezivanje SAVA_HUB baze s SAVA_TOURISM_DB
-- analitičkom bazom koristeći PostgreSQL Foreign Data Wrapper (FDW).
--
-- SAVA_HUB = operativna baza (pojedinačni objekti, eventi, infrastruktura)
-- SAVA_TOURISM_DB = analitička baza (agregirane statistike, BI paneli)
--
-- Cilj: omogućiti jednostavan pristup analitičkim podacima iz SAVA_HUB-a
--       i omogućiti sync podataka između baza.
-- =====================================================================

\set ON_ERROR_STOP on

-- =====================================================================
-- 1) KREIRANJE FOREIGN DATA WRAPPER EKSTENZIJE
-- =====================================================================

-- Potrebna ekstenzija postgres_fdw
CREATE EXTENSION IF NOT EXISTS postgres_fdw;

COMMENT ON EXTENSION postgres_fdw IS 
'Foreign Data Wrapper za pristup vanjskim PostgreSQL bazama';


-- =====================================================================
-- 2) KREIRANJE FOREIGN SERVER
-- =====================================================================

-- Definiraj vanjski server (SAVA_TOURISM_DB)
-- NAPOMENA: Prilagodi parametre prema tvojoj konfiguraciji

DROP SERVER IF EXISTS sava_tourism_server CASCADE;

CREATE SERVER sava_tourism_server
    FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (
        host 'localhost',           -- ili IP/hostname gdje je sava_tourism_db
        port '5432',                -- PostgreSQL port
        dbname 'sava_tourism_db'    -- ime vanjske baze
    );

COMMENT ON SERVER sava_tourism_server IS 
'Foreign server za pristup SAVA_TOURISM_DB analitičkoj bazi';


-- =====================================================================
-- 3) KREIRANJE USER MAPPING
-- =====================================================================

-- Mapiraj trenutnog PostgreSQL korisnika na vanjskog korisnika
-- NAPOMENA: Zamijeni 'your_user' i 'your_password' s pravim credentials

DROP USER MAPPING IF EXISTS FOR CURRENT_USER SERVER sava_tourism_server;

CREATE USER MAPPING FOR CURRENT_USER
    SERVER sava_tourism_server
    OPTIONS (
        user 'your_user',           -- PostgreSQL user za sava_tourism_db
        password 'your_password'    -- password za tog usera
    );

-- Dodatno mapiranje za savahub_admin korisnika
DROP USER MAPPING IF EXISTS FOR savahub_admin SERVER sava_tourism_server;

CREATE USER MAPPING FOR savahub_admin
    SERVER sava_tourism_server
    OPTIONS (
        user 'your_user',
        password 'your_password'
    );


-- =====================================================================
-- 4) KREIRANJE SHEME ZA FOREIGN TABLICE
-- =====================================================================

-- Kreiraj posebnu shemu za vanjske (foreign) tablice
CREATE SCHEMA IF NOT EXISTS external;

COMMENT ON SCHEMA external IS 
'Shema koja sadrži foreign tablice iz SAVA_TOURISM_DB i drugih vanjskih izvora';


-- =====================================================================
-- 5) IMPORT FOREIGN SCHEMA - Automatic Import
-- =====================================================================

-- Automatski uvezi sve tablice iz sava_tourism sheme
-- Ovo će kreirati foreign tablice u našoj external shemi

IMPORT FOREIGN SCHEMA sava_tourism
    FROM SERVER sava_tourism_server
    INTO external;

-- Alternativno, može se selektivno uvesti samo određene tablice:
-- IMPORT FOREIGN SCHEMA sava_tourism
--     LIMIT TO (
--         accommodation_statistics,
--         visitor_statistics,
--         infrastructure_index,
--         tourism_products_overview,
--         vw_accommodation_statistics_enriched,
--         vw_visitor_statistics_enriched
--     )
--     FROM SERVER sava_tourism_server
--     INTO external;


-- =====================================================================
-- 6) INTEGRACIJA - UNIFIED VIEW-I
-- =====================================================================

-- Kreiraj shemu za integracijske view-e
CREATE SCHEMA IF NOT EXISTS integration;

COMMENT ON SCHEMA integration IS 
'Integracija podataka između SAVA_HUB operativne i SAVA_TOURISM_DB analitičke baze';


-- ---------------------------------------------------------------------
-- 6.1 View: Usporedba smještaja - operativni vs statistika
-- ---------------------------------------------------------------------

CREATE OR REPLACE VIEW integration.v_accommodation_comparison AS
SELECT 
    -- SAVA_HUB operativni podaci
    sh.accommodation_id,
    sh.name AS accommodation_name,
    sh.country_code,
    c.country_name,
    sh.admin_unit_code,
    sh.location_id,
    l.name AS location_name,
    sh.facility_type,
    sh.capacity_rooms,
    sh.capacity_beds AS savahub_capacity_beds,
    sh.star_rating,
    sh.status,
    
    -- SAVA_TOURISM_DB agregirane statistike (zadnji dostupni mjesec)
    st.year AS stats_year,
    st.month AS stats_month,
    st.capacity_beds AS tourism_db_capacity_beds,
    st.arrivals AS monthly_arrivals,
    st.overnight_stays AS monthly_overnight_stays,
    st.occupancy_rate AS occupancy_rate_pct,
    st.accommodation_type AS tourism_db_type,
    
    -- Usporedba
    CASE 
        WHEN st.capacity_beds IS NULL THEN 'No statistics available'
        WHEN abs(sh.capacity_beds - st.capacity_beds) > 10 THEN 'Capacity mismatch'
        ELSE 'OK'
    END AS data_quality_flag

FROM tourism.accommodation sh
LEFT JOIN core.country c ON sh.country_code = c.country_code
LEFT JOIN core.location l ON sh.location_id = l.location_id
LEFT JOIN LATERAL (
    -- Dohvati zadnje dostupne statistike za ovu regiju/lokaciju
    SELECT *
    FROM external.accommodation_statistics ast
    WHERE ast.country_code = sh.country_code
      AND (ast.nuts_code = sh.admin_unit_code OR ast.location_name ILIKE '%' || l.name || '%')
    ORDER BY ast.year DESC, ast.month DESC
    LIMIT 1
) st ON true;

COMMENT ON VIEW integration.v_accommodation_comparison IS 
'Usporedba smještajnih objekata između SAVA_HUB registra i SAVA_TOURISM_DB statistike';


-- ---------------------------------------------------------------------
-- 6.2 View: Turistička statistika po državama (unified)
-- ---------------------------------------------------------------------

CREATE OR REPLACE VIEW integration.v_country_tourism_stats AS
SELECT 
    c.country_code,
    c.country_name,
    
    -- Broj registriranih objekata u SAVA_HUB
    COUNT(DISTINCT acc.accommodation_id) AS registered_accommodations,
    SUM(acc.capacity_beds) AS total_capacity_beds_registered,
    COUNT(DISTINCT mar.marina_id) AS registered_marinas,
    COUNT(DISTINCT rou.route_id) AS registered_cycling_routes,
    COUNT(DISTINCT att.attraction_id) AS registered_attractions,
    
    -- Statistika iz SAVA_TOURISM_DB (zadnja godina)
    st.year AS latest_stats_year,
    st.total_arrivals,
    st.total_overnight_stays,
    st.avg_occupancy_rate,
    
    -- Potencijal za rast
    CASE 
        WHEN st.total_arrivals IS NOT NULL AND COUNT(DISTINCT acc.accommodation_id) > 0 
        THEN ROUND(st.total_arrivals / COUNT(DISTINCT acc.accommodation_id), 0)
        ELSE NULL
    END AS avg_arrivals_per_accommodation

FROM core.country c
LEFT JOIN tourism.accommodation acc ON c.country_code = acc.country_code
LEFT JOIN nautical.marina mar ON c.country_code = mar.country_code
LEFT JOIN cycling.route rou ON c.country_code = rou.country_code
LEFT JOIN tourism.attraction att ON c.country_code = att.country_code
LEFT JOIN LATERAL (
    -- Dohvati zadnju godinu statistike po državi
    SELECT 
        year,
        SUM(arrivals) AS total_arrivals,
        SUM(overnight_stays) AS total_overnight_stays,
        AVG(occupancy_rate) AS avg_occupancy_rate
    FROM external.accommodation_statistics
    WHERE country_code = c.country_code
    GROUP BY year
    ORDER BY year DESC
    LIMIT 1
) st ON true
GROUP BY c.country_code, c.country_name, st.year, st.total_arrivals, 
         st.total_overnight_stays, st.avg_occupancy_rate
ORDER BY c.country_code;

COMMENT ON VIEW integration.v_country_tourism_stats IS 
'Objedinjeni pregled turističkih statistika po državama iz obje baze';


-- ---------------------------------------------------------------------
-- 6.3 View: Posjetitelji po tržištima (enriched)
-- ---------------------------------------------------------------------

CREATE OR REPLACE VIEW integration.v_visitor_statistics_enriched AS
SELECT 
    vs.country_code,
    c.country_name,
    vs.year,
    vs.month,
    vs.market,
    vs.market_name,
    vs.market_group,
    vs.arrivals,
    vs.overnight_stays,
    vs.avg_length_of_stay,
    vs.season,
    vs.distribution_channel,
    
    -- Dodatni kontekst iz SAVA_HUB
    COUNT(DISTINCT acc.accommodation_id) AS accommodations_in_region,
    COUNT(DISTINCT att.attraction_id) AS attractions_in_region,
    COUNT(DISTINCT evt.event_id) AS events_in_period
    
FROM external.vw_visitor_statistics_enriched vs
LEFT JOIN core.country c ON vs.country_code = c.country_code
LEFT JOIN tourism.accommodation acc ON vs.country_code = acc.country_code
LEFT JOIN tourism.attraction att ON vs.country_code = att.country_code
LEFT JOIN tourism.event evt 
    ON vs.country_code = evt.country_code
    AND EXTRACT(YEAR FROM evt.event_date) = vs.year
    AND EXTRACT(MONTH FROM evt.event_date) = vs.month

GROUP BY vs.country_code, c.country_name, vs.year, vs.month, vs.market,
         vs.market_name, vs.market_group, vs.arrivals, vs.overnight_stays,
         vs.avg_length_of_stay, vs.season, vs.distribution_channel
ORDER BY vs.year DESC, vs.month DESC, vs.country_code, vs.market;

COMMENT ON VIEW integration.v_visitor_statistics_enriched IS 
'Statistika posjetitelja obogaćena kontekstom iz SAVA_HUB operativne baze';


-- ---------------------------------------------------------------------
-- 6.4 View: Sava Corridor Infrastructure Overview
-- ---------------------------------------------------------------------

CREATE OR REPLACE VIEW integration.v_sava_corridor_infrastructure AS
SELECT 
    c.country_code,
    c.country_name,
    
    -- Nautička infrastruktura (SAVA_HUB)
    COUNT(DISTINCT mar.marina_id) AS marinas_count,
    SUM(mar.berths) AS total_berths,
    
    -- Biciklistička infrastruktura (SAVA_HUB)
    COUNT(DISTINCT rou.route_id) AS cycling_routes_count,
    SUM(ST_Length(rou.geometry::geography) / 1000) AS total_cycling_km,
    
    -- Infrastrukturni indeks (SAVA_TOURISM_DB)
    AVG(infra.quality_index) AS avg_quality_index,
    AVG(infra.accessibility_index) AS avg_accessibility_index,
    AVG(infra.seasonality_index) AS avg_seasonality_index,
    
    -- Smještajni kapacitet
    COUNT(DISTINCT acc.accommodation_id) AS accommodations_count,
    SUM(acc.capacity_beds) AS total_beds

FROM core.country c
LEFT JOIN nautical.marina mar ON c.country_code = mar.country_code
LEFT JOIN cycling.route rou ON c.country_code = rou.country_code
LEFT JOIN tourism.accommodation acc ON c.country_code = acc.country_code
LEFT JOIN external.infrastructure_index infra ON c.country_code = infra.country_code

GROUP BY c.country_code, c.country_name
ORDER BY c.country_code;

COMMENT ON VIEW integration.v_sava_corridor_infrastructure IS 
'Pregled infrastrukture Sava koridora iz obje baze';


-- ---------------------------------------------------------------------
-- 6.5 View: Turistički proizvodi i atrakcije
-- ---------------------------------------------------------------------

CREATE OR REPLACE VIEW integration.v_tourism_products_combined AS
SELECT 
    -- Iz SAVA_HUB
    att.attraction_id,
    att.name AS attraction_name,
    att.country_code,
    att.attraction_type,
    att.description,
    l.name AS location_name,
    l.geometry AS location_geometry,
    att.opening_hours,
    att.admission_fee,
    att.website,
    
    -- Iz SAVA_TOURISM_DB (product overview)
    tpo.product_type,
    tpo.theme,
    tpo.stage_in_lifecycle,
    tpo.visitors AS estimated_annual_visitors,
    tpo.revenues AS estimated_annual_revenues,
    tpo.pricing_category

FROM tourism.attraction att
LEFT JOIN core.location l ON att.location_id = l.location_id
LEFT JOIN external.tourism_products_overview tpo 
    ON att.country_code = tpo.country_code
    AND (tpo.location_name ILIKE '%' || l.name || '%' 
         OR tpo.notes ILIKE '%' || att.name || '%')
ORDER BY att.country_code, att.name;

COMMENT ON VIEW integration.v_tourism_products_combined IS 
'Turistički proizvodi i atrakcije - kombinacija operativnih i analitičkih podataka';


-- =====================================================================
-- 7) HELPER FUNKCIJE ZA SYNC
-- =====================================================================

-- ---------------------------------------------------------------------
-- 7.1 Funkcija: Sync smještajnih kapaciteta u SAVA_TOURISM_DB
-- ---------------------------------------------------------------------

CREATE OR REPLACE FUNCTION integration.sync_accommodation_to_tourism_db()
RETURNS TABLE (
    country_code VARCHAR(2),
    accommodations_synced INT,
    total_capacity_beds INT
) AS $$
BEGIN
    -- Ova funkcija bi mogla agregirati podatke iz SAVA_HUB
    -- i insertat ih u SAVA_TOURISM_DB preko foreign table
    
    RETURN QUERY
    SELECT 
        acc.country_code,
        COUNT(*)::INT AS accommodations_synced,
        SUM(acc.capacity_beds)::INT AS total_capacity_beds
    FROM tourism.accommodation acc
    WHERE acc.status = 'active'
    GROUP BY acc.country_code;
    
    -- Napomena: Za stvarni INSERT u external tablice potrebne su dodatne privilegije
    -- i pažljivo planiranje transakcija
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION integration.sync_accommodation_to_tourism_db() IS 
'Agregira smještajne kapacitete iz SAVA_HUB za sync u SAVA_TOURISM_DB';


-- ---------------------------------------------------------------------
-- 7.2 Funkcija: Export mjesečne statistike za BI alat
-- ---------------------------------------------------------------------

CREATE OR REPLACE FUNCTION integration.export_monthly_stats(
    p_country_code VARCHAR(2),
    p_year INT,
    p_month INT
)
RETURNS TABLE (
    metric_name TEXT,
    metric_value NUMERIC,
    source TEXT
) AS $$
BEGIN
    RETURN QUERY
    -- Statistike iz SAVA_HUB
    SELECT 
        'active_accommodations'::TEXT AS metric_name,
        COUNT(*)::NUMERIC AS metric_value,
        'SAVA_HUB'::TEXT AS source
    FROM tourism.accommodation
    WHERE country_code = p_country_code
      AND status = 'active'
    
    UNION ALL
    
    SELECT 
        'total_capacity_beds'::TEXT,
        SUM(capacity_beds)::NUMERIC,
        'SAVA_HUB'::TEXT
    FROM tourism.accommodation
    WHERE country_code = p_country_code
      AND status = 'active'
    
    UNION ALL
    
    -- Statistike iz SAVA_TOURISM_DB
    SELECT 
        'total_arrivals'::TEXT,
        SUM(arrivals)::NUMERIC,
        'SAVA_TOURISM_DB'::TEXT
    FROM external.accommodation_statistics
    WHERE country_code = p_country_code
      AND year = p_year
      AND month = p_month
    
    UNION ALL
    
    SELECT 
        'total_overnight_stays'::TEXT,
        SUM(overnight_stays)::NUMERIC,
        'SAVA_TOURISM_DB'::TEXT
    FROM external.accommodation_statistics
    WHERE country_code = p_country_code
      AND year = p_year
      AND month = p_month;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION integration.export_monthly_stats(VARCHAR, INT, INT) IS 
'Exporta mjesečne statistike iz obje baze za određenu državu i period';


-- =====================================================================
-- 8) TESTOVI I VALIDACIJA
-- =====================================================================

-- Provjeri da li su foreign tablice dostupne
SELECT 
    foreign_table_schema,
    foreign_table_name,
    foreign_server_name
FROM information_schema.foreign_tables
WHERE foreign_table_schema = 'external'
ORDER BY foreign_table_name;

-- Provjeri integraciju view-e
SELECT 
    table_schema,
    table_name,
    table_type
FROM information_schema.tables
WHERE table_schema = 'integration'
  AND table_type = 'VIEW'
ORDER BY table_name;


-- =====================================================================
-- 9) GRANT PRIVILEGIJA
-- =====================================================================

-- Omogući pristup integration i external shemama za BI alate i user-e

GRANT USAGE ON SCHEMA external TO savahub_reader;
GRANT USAGE ON SCHEMA integration TO savahub_reader;

GRANT SELECT ON ALL TABLES IN SCHEMA external TO savahub_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA integration TO savahub_reader;

-- Za admin korisnika (može i write)
GRANT ALL ON SCHEMA external TO savahub_admin;
GRANT ALL ON SCHEMA integration TO savahub_admin;


-- =====================================================================
-- KRAJ INTEGRACIJE
-- =====================================================================

-- Ispis uspješne integracije
DO $$
DECLARE
    v_foreign_tables_count INT;
    v_integration_views_count INT;
BEGIN
    SELECT COUNT(*) INTO v_foreign_tables_count
    FROM information_schema.foreign_tables
    WHERE foreign_table_schema = 'external';
    
    SELECT COUNT(*) INTO v_integration_views_count
    FROM information_schema.tables
    WHERE table_schema = 'integration' AND table_type = 'VIEW';
    
    RAISE NOTICE '========================================';
    RAISE NOTICE 'SAVA_HUB <-> SAVA_TOURISM_DB Integracija uspješna!';
    RAISE NOTICE '========================================';
    RAISE NOTICE 'Foreign tablice uvezene: %', v_foreign_tables_count;
    RAISE NOTICE 'Integracija view-i kreirani: %', v_integration_views_count;
    RAISE NOTICE '';
    RAISE NOTICE 'Korištenje:';
    RAISE NOTICE '  - Pristup vanjskim tablicama: SELECT * FROM external.<table_name>';
    RAISE NOTICE '  - Integrirani view-i: SELECT * FROM integration.v_*';
    RAISE NOTICE '  - Helper funkcije: integration.sync_accommodation_to_tourism_db()';
    RAISE NOTICE '';
END $$;
