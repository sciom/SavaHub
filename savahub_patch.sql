-- savahub_patch.sql
-- Popravci audita, dodatne tourism tablice i views koje koristi seed
-- Sigurno za višestruko pokretanje
BEGIN;
-- ============================================================================
-- 1) Popravi / standardiziraj funkciju audit.log_change
-- ============================================================================
DROP FUNCTION IF EXISTS audit.log_change() CASCADE;
CREATE FUNCTION audit.log_change()
RETURNS trigger
LANGUAGE plpgsql
AS $fn$
DECLARE
    v_changed_by text;
    v_client_ip text;
BEGIN
    SELECT current_user INTO v_changed_by;
    BEGIN
        SELECT inet_client_addr()::text INTO v_client_ip;
    EXCEPTION WHEN OTHERS THEN
        v_client_ip := NULL;
    END;
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit.change_log (
            schema_name,
            table_name,
            operation,
            record_id,
            old_data,
            new_data,
            changed_by,
            client_ip
        )
        VALUES (
            TG_TABLE_SCHEMA,
            TG_TABLE_NAME,
            'I',
            NULL,
            NULL,
            to_jsonb(NEW),
            v_changed_by,
            v_client_ip
        );
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit.change_log (
            schema_name,
            table_name,
            operation,
            record_id,
            old_data,
            new_data,
            changed_by,
            client_ip
        )
        VALUES (
            TG_TABLE_SCHEMA,
            TG_TABLE_NAME,
            'U',
            NULL,
            to_jsonb(OLD),
            to_jsonb(NEW),
            v_changed_by,
            v_client_ip
        );
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit.change_log (
            schema_name,
            table_name,
            operation,
            record_id,
            old_data,
            new_data,
            changed_by,
            client_ip
        )
        VALUES (
            TG_TABLE_SCHEMA,
            TG_TABLE_NAME,
            'D',
            NULL,
            to_jsonb(OLD),
            NULL,
            v_changed_by,
            v_client_ip
        );
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$fn$;
-- Vrati audit trigger za accommodation ako je skinut
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = 'tourism'
          AND c.relname = 'accommodation'
    ) THEN
        IF NOT EXISTS (
            SELECT 1
            FROM pg_trigger
            WHERE tgrelid = 'tourism.accommodation'::regclass
              AND tgname = 'trg_accommodation_audit'
        ) THEN
            CREATE TRIGGER trg_accommodation_audit
            AFTER INSERT OR UPDATE OR DELETE ON tourism.accommodation
            FOR EACH ROW EXECUTE FUNCTION audit.log_change();
        END IF;
    END IF;
END;
$$;
-- ============================================================================
-- 2) Dodatne tourism tablice: attraction i event
-- ============================================================================
-- event_type_enum ako već ne postoji
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_type t
        JOIN pg_namespace n ON n.oid = t.typnamespace
        WHERE n.nspname = 'tourism'
          AND t.typname = 'event_type_enum'
    ) THEN
        CREATE TYPE tourism.event_type_enum AS ENUM (
            'festival',
            'cultural',
            'sports',
            'conference',
            'other'
        );
    END IF;
END;
$$;
-- attraction (FK na reference.sbtcs_class.class_code)
DROP TABLE IF EXISTS tourism.attraction CASCADE;
CREATE TABLE tourism.attraction (
    attraction_id   uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
    location_id     uuid NOT NULL REFERENCES core.location(location_id),
    kstss_code      varchar(7) NOT NULL REFERENCES reference.sbtcs_class(class_code),
    name            text NOT NULL,
    description     text,
    opening_hours   text,
    entrance_fee    numeric(10,2),
    status          tourism.facility_status_enum NOT NULL DEFAULT 'active',
    data_quality    tourism.data_quality_enum   NOT NULL DEFAULT 'validated',
    created_at      timestamptz NOT NULL DEFAULT now(),
    updated_at      timestamptz NOT NULL DEFAULT now()
);
-- event
DROP TABLE IF EXISTS tourism.event CASCADE;
CREATE TABLE tourism.event (
    event_id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
    location_id       uuid NOT NULL REFERENCES core.location(location_id),
    name              text NOT NULL,
    description       text,
    event_type        tourism.event_type_enum NOT NULL DEFAULT 'other',
    start_date        date NOT NULL,
    end_date          date NOT NULL,
    expected_visitors integer,
    status            tourism.facility_status_enum NOT NULL DEFAULT 'active',
    created_at        timestamptz NOT NULL DEFAULT now(),
    updated_at        timestamptz NOT NULL DEFAULT now()
);
-- ============================================================================
-- 3) Views koje koristi seed: tourism.v_monthly_nights + demo view-ovi
-- ============================================================================
-- v_monthly_nights
CREATE OR REPLACE VIEW tourism.v_monthly_nights AS
SELECT
    a.accommodation_id,
    a.name,
    s.year,
    s.month,
    s.nights_domestic + s.nights_foreign AS nights_total
FROM tourism.accommodation a
JOIN tourism.accommodation_stats s
  ON s.accommodation_id = a.accommodation_id;
-- minimalni overview marinas
CREATE OR REPLACE VIEW nautical.v_marina_overview AS
SELECT
    m.marina_id,
    m.name,
    m.kstss_code,
    m.river_km
FROM nautical.marina m;
-- EuroVelo Sava
CREATE OR REPLACE VIEW cycling.v_eurovelo_sava AS
SELECT *
FROM cycling.route
WHERE route_code = 'EV6-SAVA';
-- dnevni promet (agregirano)
CREATE OR REPLACE VIEW cycling.v_daily_traffic AS
SELECT
    c.counter_id,
    c.name,
    date(r.reading_time) AS day,
    sum(coalesce(r.cyclists_total,0)) AS total_count
FROM cycling.counter c
JOIN cycling.counter_reading r
  ON r.counter_id = c.counter_id
GROUP BY c.counter_id, c.name, date(r.reading_time);
COMMIT;