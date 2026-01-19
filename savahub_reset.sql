-- savahub_reset.sql
-- RESET cijelog SavaHub modela u bazi "savahub"
-- OPREZ: briše sve podatke u shemama core, tourism, nautical, cycling, reference, audit

BEGIN;

-- 1) Drop svih SavaHub shema (i svega u njima)
DROP SCHEMA IF EXISTS audit CASCADE;
DROP SCHEMA IF EXISTS tourism CASCADE;
DROP SCHEMA IF EXISTS nautical CASCADE;
DROP SCHEMA IF EXISTS cycling CASCADE;
DROP SCHEMA IF EXISTS reference CASCADE;
DROP SCHEMA IF EXISTS core CASCADE;

COMMIT;

-- Od ovog trenutka je baza "čista" za SavaHub objekte.
-- Dalje se oslanjamo na postojeće SQL skripte u filesystemu.

-- 2) Ponovno kreiraj shemu iz glavnog DDL-a
\i savahub_schema.sql

-- 3) Primijeni glavni patch (audit, attraction/event, views)
\i savahub_patch.sql

-- 4) Primijeni dodatni patch (accommodation_stats seed + dodatni audit triggere)
\i savahub_patch2.sql

-- 5) Pokreni seed za referentne podatke i osnovne primjerke
\i savahub_seed.sql
