# SavaHub Database – Installation & Management Guide

## Overview

SavaHub je PostgreSQL/PostGIS baza podataka za turizam i infrastrukturu rijeke Save.

**Verzija:** 1.0  
**PostgreSQL:** 14+  
**PostGIS:** 3.0+  
**Datum:** Siječanj 2025

---

## Sadržaj

1. [Preduvjeti](#preduvjeti)
2. [Instalacija nove baze](#instalacija-nove-baze)
3. [Pražnjenje i reset baze](#pražnjenje-i-reset-baze)
4. [Struktura projekta](#struktura-projekta)
5. [Verifikacija instalacije](#verifikacija-instalacije)
6. [Održavanje](#održavanje)
7. [Prošireni sadržaj i analitika](#prošireni-sadržaj-i-analitika)
8. [Integracija s SAVA_TOURISM_DB](#integracija-s-sava_tourism_db)
9. [Česte greške i rješenja](#česte-greške-i-rješenja)

---

## Preduvjeti

### Softver

- **PostgreSQL 14+** instaliran i pokrenut
- **PostGIS 3.0+** ekstenzija dostupna
- **psql** klijent (dolazi s PostgreSQL instalacijom)

### Provjera verzija

```bash
psql --version
# Očekivano: psql (PostgreSQL) 14.x ili novije

psql -U postgres -c "SELECT PostGIS_Version();"
# Očekivano: 3.x ili novije
```

### Pristup bazi

Trebaš korisnika s pravima za:
- Kreiranje baze (`CREATEDB`)
- Kreiranje ekstenzija
- Kreiranje shema, tablica, funkcija

Preporuka: koristi `postgres` superuser za inicijalno postavljanje, zatim SavaHub specifične role za rad.

---

## Instalacija nove baze

### 1. Kreiraj PostgreSQL bazu i korisnika

Spoji se na PostgreSQL kao superuser:

```bash
psql -U postgres
```

U `psql` promptu:

```sql
-- Kreiraj bazu
CREATE DATABASE savahub
  WITH ENCODING 'UTF8'
       LC_COLLATE 'en_US.UTF-8'
       LC_CTYPE 'en_US.UTF-8'
       TEMPLATE template0;

-- Kreiraj administrativnog korisnika (opcionalno)
CREATE USER savahub_admin WITH PASSWORD 'tvoja_lozinka_ovdje';
ALTER USER savahub_admin WITH SUPERUSER;

-- Daj privilegije
GRANT ALL PRIVILEGES ON DATABASE savahub TO savahub_admin;

-- Izađi
\q
```

### 2. Instaliraj shemu (DDL)

Pokreni glavni DDL fajl koji kreira sve tablice, tipove, funkcije i view‑ove:

```bash
psql -U postgres -d savahub -f savahub_schema.sql
```

**Očekivani izlaz:**
- `BEGIN`
- Mnoštvo `CREATE EXTENSION`, `CREATE SCHEMA`, `CREATE TYPE`, `CREATE TABLE`, `CREATE FUNCTION`, `CREATE VIEW`
- `COMMIT`

**Ako vidiš greške** tipa `ERROR: type ... already exists`, to znači da baza nije bila prazna. Provjeri da li je ovo fresh instalacija ili trebaš reset (vidi niže).

### 3. Primijeni patch‑ove

#### Patch 1: Ispravke audit funkcije i dodatne tablice

```bash
psql -U postgres -d savahub -f savahub_patch.sql
```

**Što radi:**
- Popravlja `audit.log_change()` funkciju (tip `client_ip`)
- Dodaje tablice `tourism.attraction`, `tourism.event`
- Dodaje view‑ove `tourism.v_monthly_nights`, `nautical.v_marina_overview`, `cycling.v_eurovelo_sava`, `cycling.v_daily_traffic`

**Očekivani izlaz:**
- `BEGIN`
- `DROP FUNCTION`, `CREATE FUNCTION`
- `CREATE TABLE` za attraction/event
- `CREATE VIEW` za nekoliko view‑ova
- `COMMIT`

#### Patch 2: Dodatni seed i audit triggeri

```bash
psql -U postgres -d savahub -f savahub_patch2.sql
```

**Što radi:**
- Dodaje primjer zapisa u `tourism.accommodation_stats`
- Kreira audit trigger‑e za ključne tablice (`core.country`, `core.admin_unit`, `core.location`, `tourism.attraction`, `tourism.event`, `nautical.marina`, `cycling.route`)

**Očekivani izlaz:**
- `BEGIN`
- `INSERT 0 1` (accommodation_stats)
- `DO` (kreiranje trigger‑a)
- `COMMIT`

### 4. Napuni bazu seed podacima

```bash
psql -U postgres -d savahub -f savahub_seed.sql
```

**Što radi:**
- Puni SBTCS klasifikaciju (domains, categories, subcategories, classes)
- Dodaje 4 Sava zemlje (SI, HR, BA, RS)
- Dodaje admin jedinice (po jednu po državi)
- Dodaje primjer lokacije (Zagreb)
- Dodaje primjer smještaja (Hotel SavaLux)
- Dodaje primjer marine (Marina Zagreb)
- Dodaje primjer biciklističke rute (EuroVelo 6 - Sava)
- Kreira particije za 2025 (vessel_position, counter_reading)

**Očekivani izlaz:**
- `BEGIN`
- Niz `INSERT 0 X` (gdje je X broj redaka)
- Nekoliko `NOTICE: relation ... already exists, skipping` (particije)
- `SELECT` rezultati na kraju (demo queryi)
- `COMMIT`

**VAŽNO:** Ako vidiš `ROLLBACK` umjesto `COMMIT`, nešto je pošlo po zlu – provjeri prethodne korake ili vidi [Česte greške](#česte-greške-i-rješenja).

### 5. Verifikacija

Spoji se na bazu:

```bash
psql -U postgres -d savahub
```

Provjeri broj redaka u ključnim tablicama:

```sql
SELECT COUNT(*) FROM reference.sbtcs_class;       -- Očekivano: 4
SELECT COUNT(*) FROM core.country;                -- Očekivano: 4
SELECT COUNT(*) FROM core.admin_unit;             -- Očekivano: 8 (2 po državi)
SELECT COUNT(*) FROM core.location;               -- Očekivano: 1
SELECT COUNT(*) FROM tourism.accommodation;       -- Očekivano: 1
SELECT COUNT(*) FROM tourism.accommodation_stats; -- Očekivano: 1
SELECT COUNT(*) FROM tourism.attraction;          -- Očekivano: 1
SELECT COUNT(*) FROM tourism.event;               -- Očekivano: 1
SELECT COUNT(*) FROM nautical.marina;             -- Očekivano: 1
SELECT COUNT(*) FROM cycling.route;               -- Očekivano: 1
```

Provjeri view‑ove:

```sql
SELECT * FROM tourism.v_accommodation_by_country;
-- Treba pokazati 1 hotel u Hrvatskoj

SELECT * FROM tourism.v_monthly_nights;
-- Treba pokazati statistiku za Hotel SavaLux, srpanj 2025
```

Ako sve gornje vraća očekivane brojke, **instalacija je uspješna**.

---

## Pražnjenje i reset baze

### Opcija 1: Brzi reset (zadrži bazu, obriši samo SavaHub sheme)

Koristi ready‑made reset skriptu:

```bash
psql -U postgres -d savahub -f savahub_reset.sql
```

**Što radi:**
1. Droppa sve SavaHub sheme (`core`, `tourism`, `nautical`, `cycling`, `reference`, `audit`) zajedno sa svim objektima u njima
2. Ponovno pokreće `savahub_schema.sql`
3. Primjenjuje `savahub_patch.sql`
4. Primjenjuje `savahub_patch2.sql`
5. Pokreće `savahub_seed.sql`

**Trajanje:** ~10-30 sekundi ovisno o brzini diska.

**Rezultat:** Vraćena je baza u "fresh install" stanje s inicijalnim seed podacima.

### Opcija 2: Potpuni reset (droppa i ponovno kreira bazu)

Ako želiš potpuno "clean slate":

```bash
psql -U postgres
```

U `psql`:

```sql
-- OPREZ: briše SVE u bazi savahub
DROP DATABASE IF EXISTS savahub;

-- Ponovo kreiraj
CREATE DATABASE savahub
  WITH ENCODING 'UTF8'
       LC_COLLATE 'en_US.UTF-8'
       LC_CTYPE 'en_US.UTF-8'
       TEMPLATE template0;

\q
```

Zatim pokreni instalaciju od koraka 2 (gore).

### Opcija 3: Izbriši samo podatke (zadrži strukturu)

Ako želiš zadržati tablice i view‑ove, ali obrisati samo podatke:

```bash
psql -U postgres -d savahub
```

U `psql`:

```sql
BEGIN;

-- Briši podatke iz tablica (obrnutim redoslijedom od seed‑a, zbog FK constraint‑a)
TRUNCATE TABLE audit.change_log CASCADE;
TRUNCATE TABLE audit.import_log CASCADE;

TRUNCATE TABLE cycling.counter_reading CASCADE;
TRUNCATE TABLE cycling.counter CASCADE;
TRUNCATE TABLE cycling.route CASCADE;

TRUNCATE TABLE nautical.vessel_position CASCADE;
TRUNCATE TABLE nautical.vessel CASCADE;
TRUNCATE TABLE nautical.marina CASCADE;

TRUNCATE TABLE tourism.guest_origin CASCADE;
TRUNCATE TABLE tourism.accommodation_stats CASCADE;
TRUNCATE TABLE tourism.accommodation CASCADE;
TRUNCATE TABLE tourism.event CASCADE;
TRUNCATE TABLE tourism.attraction CASCADE;

TRUNCATE TABLE core.location CASCADE;
TRUNCATE TABLE core.admin_unit CASCADE;
TRUNCATE TABLE core.sava_river_reference CASCADE;
TRUNCATE TABLE core.country CASCADE;

TRUNCATE TABLE reference.sbtcs_class CASCADE;
TRUNCATE TABLE reference.sbtcs_subcategory CASCADE;
TRUNCATE TABLE reference.sbtcs_category CASCADE;
TRUNCATE TABLE reference.sbtcs_domain CASCADE;

COMMIT;
```

Zatim ponovo pokreni samo seed:

```bash
psql -U postgres -d savahub -f savahub_seed.sql
```

---

## Prošireni sadržaj i analitika

Nakon osnovne instalacije možeš dodati proširene podatke i analitičke view-e.

### Prošireni seed podaci

Dodaje više lokacija, hotela, marina, atrakcija i evenata:

```bash
psql -U postgres -d savahub -f savahub_extended_seed.sql
```

**Što dodaje:**
- 3 dodatne lokacije (Ljubljana, Sarajevo, Beograd)
- 3 dodatna hotela (jedan po novoj lokaciji)
- Statistike za Q2 2025
- 2 dodatne marine (Ljubljana, Beograd)
- 3 atrakcije (po jedna po novoj lokaciji)
- 3 eventi (EkoSava, Sava Sports Cup, Sava Music Fest)
- 2 dodatne biciklističke rute

### Analitički view-i

Dodaje napredne view-e za BI alate (Power BI, Tableau, Metabase):

```bash
psql -U postgres -d savahub -f savahub_analytics_views.sql
```

**View-i po kategorijama:**

**Tourism:**
- `tourism.v_tourism_performance_monthly` - mjesečne performanse po državi
- `tourism.v_accommodation_capacity_by_country` - kapaciteti po državama
- `tourism.v_top_accommodations` - top 10 objekata po kapacitetu
- `tourism.v_seasonal_trends` - sezonski trendovi
- `tourism.v_attractions_summary` - sažetak atrakcija
- `tourism.v_events_calendar` - kalendar evenata

**Nautical:**
- `nautical.v_marina_capacity_summary` - sažetak kapaciteta marina
- `nautical.v_marinas_by_river_section` - marine po dionicama Save

**Cycling:**
- `cycling.v_cycling_routes_overview` - pregled biciklističkih ruta
- `cycling.v_cycling_infrastructure_by_country` - infrastruktura po državama

**Cross-domain:**
- `tourism.v_sava_basin_tourism_index` - turistički indeks Save
- `core.v_distance_to_sava_analysis` - analiza udaljenosti od Save

### Automatski backup

Konfiguriraj automatski backup sustav:

```bash
# Učini skriptu izvršnom
chmod +x savahub_backup.sh

# Testiraj ručno
savahub_backup.sh

# Dodaj u crontab za dnevni backup u 2:00
crontab -e
# Dodaj liniju:
# 0 2 * * * savahub_backup.sh
```

Backup skripta automatski:
- Kreira full, schema-only i data-only backupove
- Zadržava backupove zadnjih 30 dana
- Organizira po datumima
- Dodaje timestamp u ime datoteke

---

## Održavanje

### Backup baze

#### Kompletni backup (struktura + podaci)

```bash
pg_dump -U postgres -d savahub -F c -f savahub_backup_$(date +%Y%m%d).dump
```

#### Samo struktura (DDL)

```bash
pg_dump -U postgres -d savahub -s -f savahub_schema_backup_$(date +%Y%m%d).sql
```

#### Samo podaci

```bash
pg_dump -U postgres -d savahub -a -f savahub_data_backup_$(date +%Y%m%d).sql
```

### Restore iz backup‑a

#### Iz custom format (.dump)

```bash
pg_restore -U postgres -d savahub -c savahub_backup_20250115.dump
```

#### Iz SQL datoteke

```bash
psql -U postgres -d savahub -f savahub_schema_backup_20250115.sql
```

### Kreiranje mjesečnih particija

SavaHub koristi particije za `nautical.vessel_position` i `cycling.counter_reading`.

Seed automatski kreira particije za Q1 2025. Za dodavanje novih particija:

```sql
-- Za februar 2026
SELECT core.create_monthly_partition('nautical', 'vessel_position', 2026, 2);
SELECT core.create_monthly_partition('cycling', 'counter_reading', 2026, 2);

-- Ili za cijelu godinu (2026)
DO $$
BEGIN
    FOR month IN 1..12 LOOP
        PERFORM core.create_monthly_partition('nautical', 'vessel_position', 2026, month);
        PERFORM core.create_monthly_partition('cycling', 'counter_reading', 2026, month);
    END LOOP;
END;
$$;
```

### Monitoring veličine baze

```sql
SELECT
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS size
FROM pg_tables
WHERE schemaname IN ('core', 'tourism', 'nautical', 'cycling', 'reference', 'audit')
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC
LIMIT 20;
```

### Vacuum i analyze

```bash
# Puni vacuum (može trajati)
psql -U postgres -d savahub -c "VACUUM FULL ANALYZE;"

# Običan vacuum (brži)
psql -U postgres -d savahub -c "VACUUM ANALYZE;"
```

---

## Integracija s SAVA_TOURISM_DB

SAVA_HUB se može povezati s SAVA_TOURISM_DB analitičkom bazom koristeći **PostgreSQL Foreign Data Wrapper (FDW)**.

### Pregled integracije

- **SAVA_HUB** = Operativna baza (pojedinačni objekti, eventi, real-time tracking)
- **SAVA_TOURISM_DB** = Analitička baza (agregirane statistike, BI paneli)

FDW omogućava:
- Pristup vanjskim tablicama kao da su lokalne
- JOIN-ove između dvije baze
- Unified view-i koji kombiniraju podatke iz obje baze

### Brza instalacija

```bash
# 1. Pripremi credentials (uredi template)
nano savahub_fdw_config_template.sql

# 2. Pokreni FDW integraciju
psql -d savahub -f savahub_fdw_integration.sql
```

### Rezultat integracije

Nakon uspješne integracije imat ćeš:

1. **Novu shemu `external`** - sadrži foreign tablice iz SAVA_TOURISM_DB:
   - `external.accommodation_statistics`
   - `external.visitor_statistics`
   - `external.infrastructure_index`
   - `external.tourism_products_overview`
   - itd.

2. **Novu shemu `integration`** - unified view-i:
   - `integration.v_accommodation_comparison` - usporedba registra i statistike
   - `integration.v_country_tourism_stats` - objedinjeni pregled po državama
   - `integration.v_visitor_statistics_enriched` - statistika posjetitelja s kontekstom
   - `integration.v_sava_corridor_infrastructure` - pregled infrastrukture
   - `integration.v_tourism_products_combined` - proizvodi i atrakcije

### Primjer korištenja

```sql
-- Pristup vanjskoj tablici
SELECT * FROM external.accommodation_statistics
WHERE country_code = 'HR' AND year = 2024;

-- Unified view
SELECT 
    country_name,
    registered_accommodations,
    total_arrivals,
    avg_arrivals_per_accommodation
FROM integration.v_country_tourism_stats;

-- Join između dvije baze
SELECT 
    acc.name AS hotel_name,
    stats.arrivals,
    stats.occupancy_rate
FROM tourism.accommodation acc
JOIN external.accommodation_statistics stats
    ON acc.country_code = stats.country_code
WHERE stats.year = 2024;
```

### Detaljnu dokumentaciju vidi u:

**[FDW_INTEGRATION_README.md](FDW_INTEGRATION_README.md)**

Uključuje:
- Detaljnu arhitekturu
- Step-by-step instalaciju
- Sve dostupne view-e i funkcije
- Use case primjere
- Security i troubleshooting

---

## Česte greške i rješenja

### Greška: `FATAL: Peer authentication failed for user "postgres"`

**Uzrok:** PostgreSQL je konfiguriran da koristi peer autentifikaciju za lokalnog korisnika.

**Rješenje 1:** Koristi `savahub_admin` umjesto `postgres`:

```bash
psql -U savahub_admin -d savahub -f savahub_schema.sql
```

**Rješenje 2:** Pokreni kao Unix user `postgres`:

```bash
sudo -u postgres psql -d savahub -f savahub_schema.sql
```

**Rješenje 3:** Promijeni `pg_hba.conf` da koristi `md5` ili `scram-sha-256` autentifikaciju:

```bash
sudo nano /etc/postgresql/14/main/pg_hba.conf
```

Promijeni liniju:

```
local   all   postgres   peer
```

u:

```
local   all   postgres   md5
```

Zatim restart PostgreSQL:

```bash
sudo systemctl restart postgresql
```

### Greška: `ERROR: type "..." already exists`

**Uzrok:** Pokušavaš pokrenuti `savahub_schema.sql` u bazi koja već ima SavaHub objekte.

**Rješenje:** Koristi reset skriptu:

```bash
psql -U postgres -d savahub -f savahub_reset.sql
```

Ili ručno dropaj sheme prije nego pokreneš schema DDL.

### Greška: `ERROR: column "client_ip" is of type inet but expression is of type text`

**Uzrok:** Stara verzija `audit.log_change()` funkcije u bazi.

**Rješenje:** Pokreni `savahub_patch.sql` koji ispravlja funkciju:

```bash
psql -U postgres -d savahub -f savahub_patch.sql
```

### Greška: `ERROR: relation "tourism.attraction" does not exist`

**Uzrok:** Nisi pokrenuo `savahub_patch.sql`.

**Rješenje:**

```bash
psql -U postgres -d savahub -f savahub_patch.sql
```

### Seed završava s `ROLLBACK` umjesto `COMMIT`

**Uzrok:** Greška negdje u seed skripti (najčešće missing FK ili audit trigger problem).

**Rješenje:**

1. Provjeri output – potraži prvu liniju koja počinje s `ERROR:`
2. Najčešći problemi:
   - Missing patch: pokreni `savahub_patch.sql` i `savahub_patch2.sql`
   - Audit funkcija nije ispravljena: vidi [Greška: column "client_ip"](#greška-error-column-client_ip-is-of-type-inet-but-expression-is-of-type-text)
3. Ako i dalje ne radi, koristi reset:

```bash
psql -U postgres -d savahub -f savahub_reset.sql
```

### View `v_monthly_nights` ne vraća podatke

**Uzrok:** Nema zapisa u `tourism.accommodation_stats`.

**Rješenje:** Pokreni `savahub_patch2.sql` koji dodaje primjer statistike:

```bash
psql -U postgres -d savahub -f savahub_patch2.sql
```

### `audit.change_log` je prazan iako radim INSERT/UPDATE

**Uzrok:** Audit trigger nije konfiguriran za tu tablicu.

**Rješenje:** `savahub_patch2.sql` dodaje audit triggere za glavne tablice. Ako trebaš audit na dodatnim tablicama:

```sql
CREATE TRIGGER trg_<table>_audit
AFTER INSERT OR UPDATE OR DELETE ON <schema>.<table>
FOR EACH ROW EXECUTE FUNCTION audit.log_change();
```

### PostGIS funkcije ne rade

**Uzrok:** PostGIS ekstenzija nije instalirana.

**Rješenje:**

```bash
# Na Ubuntu/Debian
sudo apt-get install postgresql-14-postgis-3

# Zatim u bazi
psql -U postgres -d savahub -c "CREATE EXTENSION IF NOT EXISTS postgis;"
```

---

## Kontakt i podrška

Za pitanja ili probleme:

- **Tehnička specifikacija:** `Isporuka_V_eng.tex`
- **Projekt:** SAVA_HUB
- **Datum:** Siječanj 2025

---

## Changelog

### Verzija 1.0 (Siječanj 2025)
- Inicijalna instalacija
- Sheme: core, tourism, nautical, cycling, reference, audit
- SBTCS klasifikacija
- Osnovni seed podaci (4 države, primjeri smještaja/marine/rute)
- Audit sustav
- View‑ovi za reporting
- Particionirane tablice (vessel_position, counter_reading)

---

**Kraj dokumentacije**
