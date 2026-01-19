-- savahub_patch2.sql
-- Dodatni seed + audit triggere za ključne tablice
BEGIN;
-- ============================================================================
-- 1) Seed za tourism.accommodation_stats (da v_monthly_nights ima podatke)
-- ============================================================================
-- Uzet ćemo jedini postojeći accommodation i dodati mu jedan mjesec statistike
INSERT INTO tourism.accommodation_stats (
    stats_id,
    accommodation_id,
    year,
    month,
    arrivals_domestic,
    arrivals_foreign,
    nights_domestic,
    nights_foreign,
    available_bed_nights,
    occupancy_rate_beds,
    occupancy_rate_rooms,
    avg_length_of_stay,
    revenue_total,
    revenue_eur,
    adr,
    revpar,
    data_quality,
    source_system
)
SELECT
    uuid_generate_v4(),
    a.accommodation_id,
    2025,
    7,
    500,       -- domaći dolasci
    800,       -- strani dolasci
    1500,      -- domaće noćenja
    2800,      -- strana noćenja
    240 * 31,  -- broj ležajeva * broj dana
    80.0,      -- occupancy %
    85.0,      -- occupancy rooms %
    3.0,       -- prosječan boravak
    250000.00, -- ukupni prihodi
    250000.00, -- EUR (već smo u EUR)
    120.00,    -- ADR
    95.00,     -- RevPAR
    'validated',
    'seed_script'
FROM tourism.accommodation a
LIMIT 1
ON CONFLICT DO NOTHING;
-- ============================================================================
-- 2) Audit triggere za ključne tablice (osim accommodation, koji već ima)
-- ============================================================================
-- helper: kreiraj trigger samo ako ne postoji
DO $$
DECLARE
    v_exists boolean;
BEGIN
    -- core.country
    SELECT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgrelid = 'core.country'::regclass
          AND tgname = 'trg_country_audit'
    ) INTO v_exists;
    IF NOT v_exists AND EXISTS (SELECT 1 FROM pg_class WHERE oid = 'core.country'::regclass) THEN
        CREATE TRIGGER trg_country_audit
        AFTER INSERT OR UPDATE OR DELETE ON core.country
        FOR EACH ROW EXECUTE FUNCTION audit.log_change();
    END IF;
    -- core.admin_unit
    SELECT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgrelid = 'core.admin_unit'::regclass
          AND tgname = 'trg_admin_unit_audit'
    ) INTO v_exists;
    IF NOT v_exists AND EXISTS (SELECT 1 FROM pg_class WHERE oid = 'core.admin_unit'::regclass) THEN
        CREATE TRIGGER trg_admin_unit_audit
        AFTER INSERT OR UPDATE OR DELETE ON core.admin_unit
        FOR EACH ROW EXECUTE FUNCTION audit.log_change();
    END IF;
    -- core.location
    SELECT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgrelid = 'core.location'::regclass
          AND tgname = 'trg_location_audit'
    ) INTO v_exists;
    IF NOT v_exists AND EXISTS (SELECT 1 FROM pg_class WHERE oid = 'core.location'::regclass) THEN
        CREATE TRIGGER trg_location_audit
        AFTER INSERT OR UPDATE OR DELETE ON core.location
        FOR EACH ROW EXECUTE FUNCTION audit.log_change();
    END IF;
    -- tourism.attraction
    SELECT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgrelid = 'tourism.attraction'::regclass
          AND tgname = 'trg_attraction_audit'
    ) INTO v_exists;
    IF NOT v_exists AND EXISTS (SELECT 1 FROM pg_class WHERE oid = 'tourism.attraction'::regclass) THEN
        CREATE TRIGGER trg_attraction_audit
        AFTER INSERT OR UPDATE OR DELETE ON tourism.attraction
        FOR EACH ROW EXECUTE FUNCTION audit.log_change();
    END IF;
    -- tourism.event
    SELECT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgrelid = 'tourism.event'::regclass
          AND tgname = 'trg_event_audit'
    ) INTO v_exists;
    IF NOT v_exists AND EXISTS (SELECT 1 FROM pg_class WHERE oid = 'tourism.event'::regclass) THEN
        CREATE TRIGGER trg_event_audit
        AFTER INSERT OR UPDATE OR DELETE ON tourism.event
        FOR EACH ROW EXECUTE FUNCTION audit.log_change();
    END IF;
    -- nautical.marina
    SELECT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgrelid = 'nautical.marina'::regclass
          AND tgname = 'trg_marina_audit'
    ) INTO v_exists;
    IF NOT v_exists AND EXISTS (SELECT 1 FROM pg_class WHERE oid = 'nautical.marina'::regclass) THEN
        CREATE TRIGGER trg_marina_audit
        AFTER INSERT OR UPDATE OR DELETE ON nautical.marina
        FOR EACH ROW EXECUTE FUNCTION audit.log_change();
    END IF;
    -- cycling.route
    SELECT EXISTS (
        SELECT 1 FROM pg_trigger
        WHERE tgrelid = 'cycling.route'::regclass
          AND tgname = 'trg_route_audit'
    ) INTO v_exists;
    IF NOT v_exists AND EXISTS (SELECT 1 FROM pg_class WHERE oid = 'cycling.route'::regclass) THEN
        CREATE TRIGGER trg_route_audit
        AFTER INSERT OR UPDATE OR DELETE ON cycling.route
        FOR EACH ROW EXECUTE FUNCTION audit.log_change();
    END IF;
END;
$$;
COMMIT;