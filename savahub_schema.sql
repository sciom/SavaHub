-- ============================================================================
-- SAVA_HUB PostgreSQL Schema
-- Project: Master Plan for Sustainable Tourism Development in Sava River Basin
-- Database: SAVA_HUB (Operational Database)
-- Version: 1.0
-- Date: January 2025
-- 
-- Description:
-- Complete schema structure for SAVA_HUB operational database.
-- Manages micro-level tourism data including individual facilities,
-- spatial data, real-time tracking, and operational statistics.
--
-- Modules:
-- - core:      Foundational spatial and administrative data
-- - tourism:   Accommodation, attractions, events
-- - nautical:  Marinas, vessels, AIS tracking
-- - cycling:   Routes, counters, infrastructure
-- - reference: SBTCS classification system
-- - audit:     Change tracking and import logs

BEGIN;
-- EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS postgis;
-- SCHEMAS
CREATE SCHEMA IF NOT EXISTS core;
CREATE SCHEMA IF NOT EXISTS tourism;
CREATE SCHEMA IF NOT EXISTS nautical;
CREATE SCHEMA IF NOT EXISTS cycling;
CREATE SCHEMA IF NOT EXISTS reference;
CREATE SCHEMA IF NOT EXISTS audit;
-- ENUM TYPES
CREATE TYPE audit.operation_enum AS ENUM ('I', 'U', 'D');
CREATE TYPE core.admin_level_enum AS ENUM ('country', 'region', 'county', 'municipality');
CREATE TYPE core.object_status_enum AS ENUM ('active', 'inactive', 'planned', 'closed', 'deleted');
CREATE TYPE cycling.difficulty_level_enum AS ENUM ('easy', 'moderate', 'difficult', 'expert');
CREATE TYPE cycling.route_status_enum AS ENUM ('planned', 'in_development', 'signposted', 'temporarily_closed', 'closed');
CREATE TYPE cycling.route_type_enum AS ENUM ('long_distance', 'regional', 'local', 'urban');
CREATE TYPE cycling.surface_type_enum AS ENUM ('paved', 'unpaved', 'mixed');
CREATE TYPE nautical.marina_status_enum AS ENUM ('active', 'inactive', 'planned', 'closed');
CREATE TYPE nautical.marina_type_enum AS ENUM ('full_service', 'basic', 'anchorage');
CREATE TYPE tourism.data_quality_enum AS ENUM ('raw', 'validated', 'estimated', 'corrected');
CREATE TYPE tourism.event_type_enum AS ENUM ('festival', 'cultural', 'sports', 'conference', 'other');
CREATE TYPE tourism.facility_status_enum AS ENUM ('active', 'temporarily_closed', 'permanently_closed', 'under_construction');
CREATE TYPE tourism.owner_type_enum AS ENUM ('public', 'private', 'public_private', 'other');
-- TABLES
-- ----------------------------------------------------------------------------
-- Schema: reference
-- Table: reference.sbtcs_category
CREATE TABLE IF NOT EXISTS reference.sbtcs_category (
    category_code VARCHAR(2) NOT NULL,
    domain_code CHAR(1) NOT NULL,
    name_en VARCHAR(200) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- Table: reference.sbtcs_class
CREATE TABLE IF NOT EXISTS reference.sbtcs_class (
    class_code VARCHAR(7) NOT NULL,
    subcategory_code VARCHAR(4) NOT NULL,
-- Table: reference.sbtcs_domain
CREATE TABLE IF NOT EXISTS reference.sbtcs_domain (
-- Table: reference.sbtcs_subcategory
CREATE TABLE IF NOT EXISTS reference.sbtcs_subcategory (
-- Schema: core
-- Table: core.admin_unit
CREATE TABLE IF NOT EXISTS core.admin_unit (
    unit_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    country_code CHAR(2) NOT NULL,
    parent_unit_id UUID,
    admin_level core.admin_level_enum NOT NULL,
    nuts_code VARCHAR(5),
    national_code VARCHAR(20),
    name_local VARCHAR(100) NOT NULL,
    name_en VARCHAR(100),
    in_sava_basin BOOLEAN NOT NULL,
    basin_coverage_pct NUMERIC(5,2),
    area_km2 NUMERIC(10,2),
    population INTEGER,
    population_year SMALLINT,
    geometry public.geometry,
    centroid public.geometry,
    valid_from DATE NOT NULL,
    valid_to DATE,
    is_active BOOLEAN NOT NULL,
-- Table: core.country
CREATE TABLE IF NOT EXISTS core.country (
    country_code3 CHAR(3),
    numeric_code SMALLINT,
    name_hr VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    name_local VARCHAR(100),
    capital_city VARCHAR(100),
    currency_code CHAR(3),
    phone_prefix VARCHAR(10),
    is_sava_country BOOLEAN NOT NULL,
    is_eu_member BOOLEAN NOT NULL,
-- Table: core.location
CREATE TABLE IF NOT EXISTS core.location (
    location_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    admin_unit_id UUID NOT NULL,
    address_line1 VARCHAR(200),
    address_line2 VARCHAR(200),
    postal_code VARCHAR(20),
    city VARCHAR(100) NOT NULL,
    latitude NUMERIC(9,6) NOT NULL,
    longitude NUMERIC(9,6) NOT NULL,
    elevation_m INTEGER,
    distance_to_sava_km NUMERIC(6,2),
    river_km NUMERIC(6,2),
    river_bank CHAR(1),
    geocode_source VARCHAR(50),
    geocode_accuracy VARCHAR(20),
-- Table: core.sava_river_reference
CREATE TABLE IF NOT EXISTS core.sava_river_reference (
    segment_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    river_km_from NUMERIC(6,2) NOT NULL,
    river_km_to NUMERIC(6,2) NOT NULL,
    geometry public.geometry NOT NULL,
-- Schema: tourism
-- Table: tourism.accommodation
CREATE TABLE IF NOT EXISTS tourism.accommodation (
    accommodation_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    location_id UUID NOT NULL,
    kstss_code VARCHAR(15) NOT NULL,
    national_id VARCHAR(50),
    name VARCHAR(200) NOT NULL,
    name_en VARCHAR(200),
    category_stars SMALLINT,
    chain_brand VARCHAR(100),
    owner_type tourism.owner_type_enum,
    operator_name VARCHAR(200),
    year_established SMALLINT,
    year_last_renovation SMALLINT,
    total_rooms INTEGER NOT NULL,
    total_beds INTEGER NOT NULL,
    extra_beds INTEGER,
    total_capacity INTEGER,
    seasonal_operation BOOLEAN NOT NULL,
    season_start_month SMALLINT,
    season_end_month SMALLINT,
    bike_friendly BOOLEAN,
    eco_certified BOOLEAN,
    accessibility_level VARCHAR(20),
    website_url VARCHAR(500),
    email VARCHAR(200),
    phone VARCHAR(50),
    status tourism.facility_status_enum NOT NULL,
    data_source VARCHAR(50) NOT NULL,
    last_verified_date DATE,
-- Table: tourism.accommodation_stats
CREATE TABLE IF NOT EXISTS tourism.accommodation_stats (
    stats_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    accommodation_id UUID NOT NULL,
    year SMALLINT NOT NULL,
    month SMALLINT NOT NULL,
    arrivals_domestic INTEGER,
    arrivals_foreign INTEGER,
    arrivals_total INTEGER,
    nights_domestic INTEGER,
    nights_foreign INTEGER,
    nights_total INTEGER,
    available_bed_nights INTEGER,
    occupancy_rate_beds NUMERIC(5,2),
    occupancy_rate_rooms NUMERIC(5,2),
    avg_length_of_stay NUMERIC(4,2),
    revenue_total NUMERIC(15,2),
    revenue_eur NUMERIC(15,2),
    adr NUMERIC(10,2),
    revpar NUMERIC(10,2),
    data_quality tourism.data_quality_enum,
    source_system VARCHAR(50) NOT NULL,
-- Table: tourism.attraction
CREATE TABLE IF NOT EXISTS tourism.attraction (
    attraction_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    kstss_code VARCHAR(7) NOT NULL,
    name TEXT NOT NULL,
    opening_hours TEXT,
    entrance_fee NUMERIC(10,2),
    status tourism.facility_status_enum NOT NULL DEFAULT 'active'::tourism.facility_status_enum,
    data_quality tourism.data_quality_enum NOT NULL DEFAULT 'validated'::tourism.data_quality_enum,
-- Table: tourism.event
CREATE TABLE IF NOT EXISTS tourism.event (
    event_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    event_type tourism.event_type_enum NOT NULL DEFAULT 'other'::tourism.event_type_enum,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    expected_visitors INTEGER,
-- Table: tourism.guest_origin
CREATE TABLE IF NOT EXISTS tourism.guest_origin (
    origin_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    stats_id UUID NOT NULL,
    arrivals INTEGER NOT NULL,
    nights INTEGER NOT NULL,
    avg_stay NUMERIC(6,2),
-- Schema: nautical
-- Table: nautical.marina
CREATE TABLE IF NOT EXISTS nautical.marina (
    marina_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    marina_type nautical.marina_type_enum NOT NULL,
    river_km NUMERIC(6,2) NOT NULL,
    total_berths INTEGER,
    berths_visitors INTEGER,
    berths_permanent INTEGER,
    max_boat_length_m NUMERIC(5,2),
    max_draft_m NUMERIC(4,2),
    has_fuel_station BOOLEAN,
    has_electricity BOOLEAN,
    has_water BOOLEAN,
    has_wifi BOOLEAN,
    has_repair_service BOOLEAN,
    vhf_channel VARCHAR(10),
    operating_season VARCHAR(50),
    status nautical.marina_status_enum NOT NULL,
-- Table: nautical.vessel
CREATE TABLE IF NOT EXISTS nautical.vessel (
    vessel_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    marina_id UUID,
    name VARCHAR(200),
    mmsi VARCHAR(20),
    imo VARCHAR(20),
    call_sign VARCHAR(20),
    flag_country_code CHAR(2),
    vessel_type VARCHAR(50),
    length_m NUMERIC(6,2),
    width_m NUMERIC(6,2),
    draft_m NUMERIC(5,2),
-- Table: nautical.vessel_position
CREATE TABLE IF NOT EXISTS nautical.vessel_position (
    vessel_id UUID NOT NULL,
    position_time TIMESTAMPTZ NOT NULL,
    sog_knots NUMERIC(6,2),
    cog_degrees NUMERIC(6,2),
    heading NUMERIC(6,2),
    nav_status VARCHAR(50),
    draught_m NUMERIC(5,2),
    eta TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
-- Table: nautical.vessel_position_2025_01
CREATE TABLE IF NOT EXISTS nautical.vessel_position_2025_01 (
-- Table: nautical.vessel_position_2025_02
CREATE TABLE IF NOT EXISTS nautical.vessel_position_2025_02 (
-- Table: nautical.vessel_position_2025_03
CREATE TABLE IF NOT EXISTS nautical.vessel_position_2025_03 (
-- Schema: cycling
-- Table: cycling.counter
CREATE TABLE IF NOT EXISTS cycling.counter (
    counter_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    route_id UUID,
    counter_code VARCHAR(50),
    installation_date DATE,
    sensor_type VARCHAR(50),
    directionality VARCHAR(20),
-- Table: cycling.counter_reading
CREATE TABLE IF NOT EXISTS cycling.counter_reading (
    counter_id UUID NOT NULL,
    reading_time TIMESTAMPTZ NOT NULL,
    cyclists_total INTEGER,
    cyclists_in INTEGER,
    cyclists_out INTEGER,
    pedestrians INTEGER,
    temperature_c NUMERIC(5,2),
    precipitation_mm NUMERIC(6,2),
-- Table: cycling.counter_reading_2025_01
CREATE TABLE IF NOT EXISTS cycling.counter_reading_2025_01 (
-- Table: cycling.counter_reading_2025_02
CREATE TABLE IF NOT EXISTS cycling.counter_reading_2025_02 (
-- Table: cycling.counter_reading_2025_03
CREATE TABLE IF NOT EXISTS cycling.counter_reading_2025_03 (
-- Table: cycling.route
CREATE TABLE IF NOT EXISTS cycling.route (
    route_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    route_code VARCHAR(20),
    route_type cycling.route_type_enum NOT NULL,
    eurovelo_number SMALLINT,
    total_length_km NUMERIC(8,2) NOT NULL,
    sava_basin_length_km NUMERIC(8,2),
    difficulty_level cycling.difficulty_level_enum,
    surface_type_primary cycling.surface_type_enum,
    surface_paved_pct NUMERIC(5,2),
    elevation_gain_m INTEGER,
    elevation_loss_m INTEGER,
    countries_crossed TEXT[],
    gpx_file_url VARCHAR(500),
    signage_status VARCHAR(50),
    status cycling.route_status_enum NOT NULL,
-- Schema: audit
-- Table: audit.change_log
CREATE TABLE IF NOT EXISTS audit.change_log (
    change_id BIGINT NOT NULL DEFAULT nextval('audit.change_log_change_id_seq'::regclass),
    schema_name TEXT NOT NULL,
    table_name TEXT NOT NULL,
    record_id UUID,
    operation audit.operation_enum NOT NULL,
    old_data JSONB,
    new_data JSONB,
    changed_by TEXT,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    client_ip INET
-- Table: audit.import_log
CREATE TABLE IF NOT EXISTS audit.import_log (
    import_id BIGINT NOT NULL DEFAULT nextval('audit.import_log_import_id_seq'::regclass),
    source_system VARCHAR(100) NOT NULL,
    started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    finished_at TIMESTAMPTZ,
    status VARCHAR(20),
    records_inserted INTEGER,
    records_updated INTEGER,
    records_failed INTEGER
-- PRIMARY KEYS
ALTER TABLE audit.change_log ADD PRIMARY KEY (change_id);
ALTER TABLE audit.import_log ADD PRIMARY KEY (import_id);
ALTER TABLE core.admin_unit ADD PRIMARY KEY (unit_id);
ALTER TABLE core.country ADD PRIMARY KEY (country_code);
ALTER TABLE core.location ADD PRIMARY KEY (location_id);
ALTER TABLE core.sava_river_reference ADD PRIMARY KEY (segment_id);
ALTER TABLE cycling.counter ADD PRIMARY KEY (counter_id);
ALTER TABLE cycling.counter_reading ADD PRIMARY KEY (counter_id, reading_time);
ALTER TABLE cycling.counter_reading_2025_01 ADD PRIMARY KEY (counter_id, reading_time);
ALTER TABLE cycling.counter_reading_2025_02 ADD PRIMARY KEY (counter_id, reading_time);
ALTER TABLE cycling.counter_reading_2025_03 ADD PRIMARY KEY (counter_id, reading_time);
ALTER TABLE cycling.route ADD PRIMARY KEY (route_id);
ALTER TABLE nautical.marina ADD PRIMARY KEY (marina_id);
ALTER TABLE nautical.vessel ADD PRIMARY KEY (vessel_id);
ALTER TABLE nautical.vessel_position ADD PRIMARY KEY (vessel_id, position_time);
ALTER TABLE nautical.vessel_position_2025_01 ADD PRIMARY KEY (vessel_id, position_time);
ALTER TABLE nautical.vessel_position_2025_02 ADD PRIMARY KEY (vessel_id, position_time);
ALTER TABLE nautical.vessel_position_2025_03 ADD PRIMARY KEY (vessel_id, position_time);
ALTER TABLE reference.sbtcs_category ADD PRIMARY KEY (category_code);
ALTER TABLE reference.sbtcs_class ADD PRIMARY KEY (class_code);
ALTER TABLE reference.sbtcs_domain ADD PRIMARY KEY (domain_code);
ALTER TABLE reference.sbtcs_subcategory ADD PRIMARY KEY (subcategory_code);
ALTER TABLE tourism.accommodation ADD PRIMARY KEY (accommodation_id);
ALTER TABLE tourism.accommodation_stats ADD PRIMARY KEY (stats_id);
ALTER TABLE tourism.attraction ADD PRIMARY KEY (attraction_id);
ALTER TABLE tourism.event ADD PRIMARY KEY (event_id);
ALTER TABLE tourism.guest_origin ADD PRIMARY KEY (origin_id);
-- FOREIGN KEYS
ALTER TABLE core.admin_unit ADD CONSTRAINT admin_unit_parent_unit_id_fkey FOREIGN KEY (parent_unit_id) REFERENCES core.admin_unit(unit_id);
ALTER TABLE core.admin_unit ADD CONSTRAINT admin_unit_country_code_fkey FOREIGN KEY (country_code) REFERENCES core.country(country_code);
ALTER TABLE core.location ADD CONSTRAINT location_admin_unit_id_fkey FOREIGN KEY (admin_unit_id) REFERENCES core.admin_unit(unit_id);
ALTER TABLE cycling.counter ADD CONSTRAINT counter_location_id_fkey FOREIGN KEY (location_id) REFERENCES core.location(location_id);
ALTER TABLE cycling.counter ADD CONSTRAINT counter_route_id_fkey FOREIGN KEY (route_id) REFERENCES cycling.route(route_id);
ALTER TABLE cycling.counter_reading ADD CONSTRAINT counter_reading_counter_id_fkey FOREIGN KEY (counter_id) REFERENCES cycling.counter(counter_id);
ALTER TABLE cycling.counter_reading_2025_01 ADD CONSTRAINT counter_reading_counter_id_fkey FOREIGN KEY (counter_id) REFERENCES cycling.counter(counter_id);
ALTER TABLE cycling.counter_reading_2025_02 ADD CONSTRAINT counter_reading_counter_id_fkey FOREIGN KEY (counter_id) REFERENCES cycling.counter(counter_id);
ALTER TABLE cycling.counter_reading_2025_03 ADD CONSTRAINT counter_reading_counter_id_fkey FOREIGN KEY (counter_id) REFERENCES cycling.counter(counter_id);
ALTER TABLE cycling.route ADD CONSTRAINT route_kstss_code_fkey FOREIGN KEY (kstss_code) REFERENCES reference.sbtcs_class(class_code);
ALTER TABLE nautical.marina ADD CONSTRAINT marina_kstss_code_fkey FOREIGN KEY (kstss_code) REFERENCES reference.sbtcs_class(class_code);
ALTER TABLE nautical.marina ADD CONSTRAINT marina_location_id_fkey FOREIGN KEY (location_id) REFERENCES core.location(location_id);
ALTER TABLE nautical.vessel ADD CONSTRAINT vessel_flag_country_code_fkey FOREIGN KEY (flag_country_code) REFERENCES core.country(country_code);
ALTER TABLE nautical.vessel ADD CONSTRAINT vessel_marina_id_fkey FOREIGN KEY (marina_id) REFERENCES nautical.marina(marina_id);
ALTER TABLE nautical.vessel_position ADD CONSTRAINT vessel_position_vessel_id_fkey FOREIGN KEY (vessel_id) REFERENCES nautical.vessel(vessel_id);
ALTER TABLE nautical.vessel_position_2025_01 ADD CONSTRAINT vessel_position_vessel_id_fkey FOREIGN KEY (vessel_id) REFERENCES nautical.vessel(vessel_id);
ALTER TABLE nautical.vessel_position_2025_02 ADD CONSTRAINT vessel_position_vessel_id_fkey FOREIGN KEY (vessel_id) REFERENCES nautical.vessel(vessel_id);
ALTER TABLE nautical.vessel_position_2025_03 ADD CONSTRAINT vessel_position_vessel_id_fkey FOREIGN KEY (vessel_id) REFERENCES nautical.vessel(vessel_id);
ALTER TABLE reference.sbtcs_category ADD CONSTRAINT sbtcs_category_domain_code_fkey FOREIGN KEY (domain_code) REFERENCES reference.sbtcs_domain(domain_code);
ALTER TABLE reference.sbtcs_class ADD CONSTRAINT sbtcs_class_subcategory_code_fkey FOREIGN KEY (subcategory_code) REFERENCES reference.sbtcs_subcategory(subcategory_code);
ALTER TABLE reference.sbtcs_subcategory ADD CONSTRAINT sbtcs_subcategory_category_code_fkey FOREIGN KEY (category_code) REFERENCES reference.sbtcs_category(category_code);
ALTER TABLE tourism.accommodation ADD CONSTRAINT accommodation_location_id_fkey FOREIGN KEY (location_id) REFERENCES core.location(location_id);
ALTER TABLE tourism.accommodation ADD CONSTRAINT accommodation_kstss_code_fkey FOREIGN KEY (kstss_code) REFERENCES reference.sbtcs_class(class_code);
ALTER TABLE tourism.accommodation_stats ADD CONSTRAINT accommodation_stats_accommodation_id_fkey FOREIGN KEY (accommodation_id) REFERENCES tourism.accommodation(accommodation_id);
ALTER TABLE tourism.attraction ADD CONSTRAINT attraction_location_id_fkey FOREIGN KEY (location_id) REFERENCES core.location(location_id);
ALTER TABLE tourism.attraction ADD CONSTRAINT attraction_kstss_code_fkey FOREIGN KEY (kstss_code) REFERENCES reference.sbtcs_class(class_code);
ALTER TABLE tourism.event ADD CONSTRAINT event_location_id_fkey FOREIGN KEY (location_id) REFERENCES core.location(location_id);
ALTER TABLE tourism.guest_origin ADD CONSTRAINT guest_origin_stats_id_fkey FOREIGN KEY (stats_id) REFERENCES tourism.accommodation_stats(stats_id);
ALTER TABLE tourism.guest_origin ADD CONSTRAINT guest_origin_country_code_fkey FOREIGN KEY (country_code) REFERENCES core.country(country_code);
COMMIT;
