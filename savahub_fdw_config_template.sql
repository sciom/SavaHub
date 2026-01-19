-- =====================================================================
-- KONFIGURACIJA ZA FOREIGN DATA WRAPPER
-- =====================================================================
-- Ova skripta sadrži primjer konfiguracije koja se mora prilagoditi
-- prije pokretanja savahub_fdw_integration.sql
-- =====================================================================

-- NAPOMENA: Prije pokretanja glavne FDW integracije, zamijeni placeholder
--           vrijednosti sa stvarnim credentials i hostnameovima

-- =====================================================================
-- 1) KONFIGURACIJA PARAMETARA
-- =====================================================================

-- Parametri vanjskog servera (SAVA_TOURISM_DB)
\set fdw_host 'localhost'              -- ili IP adresa: '192.168.1.100'
\set fdw_port '5432'                   -- PostgreSQL port
\set fdw_dbname 'sava_tourism_db'      -- Ime vanjske baze
\set fdw_user 'your_user'              -- PostgreSQL user sa pristupom
\set fdw_password 'your_password'      -- Password za tog usera

-- Za security, preporučuje se koristiti .pgpass datoteku umjesto hardcoded passworda
-- Kreiraj ~/.pgpass datoteku sa:
-- localhost:5432:sava_tourism_db:your_user:your_password
-- chmod 600 ~/.pgpass


-- =====================================================================
-- 2) KREIRANJE KORISNIKA (ako ne postoje)
-- =====================================================================

-- Ako SAVA_TOURISM_DB nema odgovarajućeg korisnika, kreiraj ga:

-- Na SAVA_TOURISM_DB bazi pokreni:
-- CREATE USER savahub_fdw_user WITH PASSWORD 'secure_password_here';
-- GRANT USAGE ON SCHEMA sava_tourism TO savahub_fdw_user;
-- GRANT SELECT ON ALL TABLES IN SCHEMA sava_tourism TO savahub_fdw_user;
-- GRANT SELECT ON ALL SEQUENCES IN SCHEMA sava_tourism TO savahub_fdw_user;


-- =====================================================================
-- 3) TESTIRANJE KONEKCIJE
-- =====================================================================

-- Prije pokretanja FDW integracije, testiraj konekciju:

-- psql -h localhost -p 5432 -U your_user -d sava_tourism_db -c "SELECT version();"


-- =====================================================================
-- 4) SIGURNOSNE PREPORUKE
-- =====================================================================

-- 1. Koristi read-only usera za FDW konekciju
-- 2. Ograniči network access (pg_hba.conf)
-- 3. Koristi SSL konekcije za produkciju:
--    CREATE SERVER sava_tourism_server
--        FOREIGN DATA WRAPPER postgres_fdw
--        OPTIONS (
--            host 'remote-host',
--            port '5432',
--            dbname 'sava_tourism_db',
--            sslmode 'require'  -- ili 'verify-full'
--        );


-- =====================================================================
-- 5) POSTAVLJANJE .pgpass DATOTEKE (preporučeno)
-- =====================================================================

-- Na Linux/Mac sustavu:
-- echo "localhost:5432:sava_tourism_db:savahub_fdw_user:your_password" >> ~/.pgpass
-- chmod 600 ~/.pgpass

-- Na Windows:
-- %APPDATA%\postgresql\pgpass.conf
-- localhost:5432:sava_tourism_db:savahub_fdw_user:your_password


-- =====================================================================
-- 6) NAKON KONFIGURACIJE, POKRENI:
-- =====================================================================

-- psql -d savahub -f savahub_fdw_integration.sql
