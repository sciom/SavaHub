# SAVA_HUB ↔ SAVA_TOURISM_DB Integracija

## Pregled

Ova integracija povezuje dvije komplementarne PostgreSQL baze:

1. **SAVA_HUB** (`savahub`) - Operativna baza
   - Registar turističkih objekata (hoteli, marine, atrakcije)
   - Geospatial podaci (PostGIS)
   - Eventi, nautički i biciklistički turizam
   - Real-time tracking (plovila, brojači)

2. **SAVA_TOURISM_DB** (`sava_tourism_db`) - Analitička baza
   - Agregirane statistike po državama/regijama
   - Paneli posjetitelja po tržištima
   - Infrastrukturni indeksi
   - Materijalizirani view-i za BI alate

## Arhitektura integracije

Koristi se **PostgreSQL Foreign Data Wrapper (FDW)** koji omogućava:
- Pristup vanjskim tablicama kao da su lokalne
- Transparentno izvršavanje upita na vanjskoj bazi
- Mogućnost JOIN-ova između dvije baze
- Read i write operacije (ovisno o privilegijama)

```
┌─────────────────────────────────────────────────────┐
│                    SAVA_HUB                         │
│                   (savahub)                         │
│                                                     │
│  Sheme:                                            │
│  ├─ core (country, admin_unit, location)          │
│  ├─ tourism (accommodation, attraction, event)     │
│  ├─ nautical (marina, vessel, vessel_position)    │
│  ├─ cycling (route, counter, counter_reading)     │
│  ├─ reference (SBTCS classification)              │
│  └─ audit (change_log, import_log)                │
│                                                     │
│  ┌─────────────────────────────────────┐           │
│  │  NOVE SHEME (nakon integracije):    │           │
│  ├─────────────────────────────────────┤           │
│  │  external.*                         │←──────┐   │
│  │  └─ Foreign tablice iz              │       │   │
│  │     sava_tourism_db                 │       │   │
│  │                                     │       │   │
│  │  integration.*                      │       │   │
│  │  └─ Unified view-i koji kombiniraju │       │   │
│  │     podatke iz obje baze            │       │   │
│  └─────────────────────────────────────┘       │   │
└─────────────────────────────────────────────────┼───┘
                                                  │
                          Foreign Data Wrapper    │
                          (postgres_fdw)          │
                                                  │
┌─────────────────────────────────────────────────┼───┐
│              SAVA_TOURISM_DB                    │   │
│             (sava_tourism_db)                   │   │
│                                                 │   │
│  Shema: sava_tourism                            │   │
│  ├─ accommodation_statistics        ────────────┘   │
│  ├─ visitor_statistics                              │
│  ├─ infrastructure_index                            │
│  ├─ tourism_products_overview                       │
│  ├─ raw_tourism_data                                │
│  ├─ vw_accommodation_statistics_enriched            │
│  └─ tourism_country_year_mv (materialized)          │
└─────────────────────────────────────────────────────┘
```

## Instalacija i konfiguracija

### Preduvjeti

1. PostgreSQL 14+ sa `postgres_fdw` ekstenzijom
2. Obje baze moraju biti dostupne (ista ili različita instanca)
3. Korisnik s odgovarajućim privilegijama

### Korak 1: Priprema SAVA_TOURISM_DB baze

Na `sava_tourism_db` bazi kreiraj read-only korisnika:

```sql
-- Spoji se na sava_tourism_db
psql -d sava_tourism_db

-- Kreiraj FDW korisnika
CREATE USER savahub_fdw_user WITH PASSWORD 'secure_password_123';

-- Daj privilegije za čitanje
GRANT USAGE ON SCHEMA sava_tourism TO savahub_fdw_user;
GRANT SELECT ON ALL TABLES IN SCHEMA sava_tourism TO savahub_fdw_user;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA sava_tourism TO savahub_fdw_user;

-- Za buduće tablice
ALTER DEFAULT PRIVILEGES IN SCHEMA sava_tourism 
    GRANT SELECT ON TABLES TO savahub_fdw_user;
```

### Korak 2: Konfiguracija credentials

**Opcija A: Koristi `.pgpass` datoteku (preporučeno)**

```bash
# Linux/Mac
echo "localhost:5432:sava_tourism_db:savahub_fdw_user:secure_password_123" >> ~/.pgpass
chmod 600 ~/.pgpass

# Windows: %APPDATA%\postgresql\pgpass.conf
# localhost:5432:sava_tourism_db:savahub_fdw_user:secure_password_123
```

**Opcija B: Hardcoded u SQL skripti**

Uredi `savahub_fdw_integration.sql` i zamijeni:
```sql
OPTIONS (
    user 'your_user',           -- Zamijeni sa: savahub_fdw_user
    password 'your_password'    -- Zamijeni sa: secure_password_123
);
```

### Korak 3: Testiranje konekcije

```bash
# Testiraj da možeš pristupiti SAVA_TOURISM_DB
psql -h localhost -p 5432 -U savahub_fdw_user -d sava_tourism_db -c "SELECT COUNT(*) FROM sava_tourism.countries;"
```

### Korak 4: Pokretanje integracije

```bash
# Spoji se na SAVA_HUB bazu
cd /home/branimir/Documents/Projekti/Sava_2026/SAVA_HUB

# Pokreni FDW integraciju
psql -d savahub -f savahub_fdw_integration.sql
```

Ako je sve uspješno, vidjet ćeš poruku:
```
========================================
SAVA_HUB <-> SAVA_TOURISM_DB Integracija uspješna!
========================================
Foreign tablice uvezene: X
Integracija view-i kreirani: 5
```

## Korištenje

### 1. Pristup vanjskim tablicama

Sve tablice iz `sava_tourism_db` dostupne su kroz `external` shemu:

```sql
-- Direktan pristup vanjskoj tablici
SELECT * FROM external.accommodation_statistics
WHERE country_code = 'HR' 
  AND year = 2024
ORDER BY month;

-- Join između dvije baze
SELECT 
    acc.name AS hotel_name,
    acc.country_code,
    stats.arrivals,
    stats.overnight_stays,
    stats.occupancy_rate
FROM tourism.accommodation acc
JOIN external.accommodation_statistics stats
    ON acc.country_code = stats.country_code
WHERE acc.status = 'active'
  AND stats.year = 2024;
```

### 2. Integrirani view-i

#### `integration.v_accommodation_comparison`

Usporedba smještajnih objekata između registra i statistike:

```sql
SELECT 
    accommodation_name,
    country_name,
    savahub_capacity_beds,
    tourism_db_capacity_beds,
    monthly_arrivals,
    occupancy_rate_pct,
    data_quality_flag
FROM integration.v_accommodation_comparison
WHERE country_code = 'HR'
  AND data_quality_flag != 'OK';
```

#### `integration.v_country_tourism_stats`

Objedinjeni pregled turističke statistike po državama:

```sql
SELECT 
    country_name,
    registered_accommodations,
    total_capacity_beds_registered,
    registered_marinas,
    registered_cycling_routes,
    latest_stats_year,
    total_arrivals,
    total_overnight_stays,
    avg_arrivals_per_accommodation
FROM integration.v_country_tourism_stats
ORDER BY total_arrivals DESC;
```

#### `integration.v_visitor_statistics_enriched`

Statistika posjetitelja s kontekstom:

```sql
SELECT 
    country_name,
    year,
    month,
    market_name,
    arrivals,
    overnight_stays,
    avg_length_of_stay,
    accommodations_in_region,
    attractions_in_region,
    events_in_period
FROM integration.v_visitor_statistics_enriched
WHERE country_code = 'HR'
  AND year = 2024
  AND market_group = 'International_EU'
ORDER BY arrivals DESC;
```

#### `integration.v_sava_corridor_infrastructure`

Pregled infrastrukture Sava koridora:

```sql
SELECT 
    country_name,
    marinas_count,
    total_berths,
    cycling_routes_count,
    total_cycling_km,
    avg_quality_index,
    avg_accessibility_index,
    accommodations_count,
    total_beds
FROM integration.v_sava_corridor_infrastructure
ORDER BY country_code;
```

#### `integration.v_tourism_products_combined`

Turistički proizvodi i atrakcije:

```sql
SELECT 
    attraction_name,
    country_code,
    attraction_type,
    location_name,
    product_type,
    theme,
    stage_in_lifecycle,
    estimated_annual_visitors,
    estimated_annual_revenues
FROM integration.v_tourism_products_combined
WHERE country_code = 'SI'
ORDER BY estimated_annual_visitors DESC;
```

### 3. Helper funkcije

#### `integration.sync_accommodation_to_tourism_db()`

Priprema agregiranih podataka za sync:

```sql
SELECT * FROM integration.sync_accommodation_to_tourism_db();
```

Output:
```
 country_code | accommodations_synced | total_capacity_beds
--------------+-----------------------+---------------------
 SI           |                     5 |                 450
 HR           |                    12 |                1200
 BA           |                     3 |                 280
 RS           |                     8 |                 760
```

#### `integration.export_monthly_stats(country, year, month)`

Export mjesečnih statistika:

```sql
SELECT * FROM integration.export_monthly_stats('HR', 2024, 7);
```

Output:
```
      metric_name       | metric_value |     source      
------------------------+--------------+-----------------
 active_accommodations  |           12 | SAVA_HUB
 total_capacity_beds    |         1200 | SAVA_HUB
 total_arrivals         |        45000 | SAVA_TOURISM_DB
 total_overnight_stays  |       135000 | SAVA_TOURISM_DB
```

## Use Case primjeri

### UC1: BI Dashboard - Usporedba registriranog i stvarnog kapaciteta

```sql
-- Za Power BI / Tableau / Metabase
SELECT 
    c.country_name,
    COUNT(DISTINCT acc.accommodation_id) AS registered_objects,
    SUM(acc.capacity_beds) AS registered_capacity,
    stats.total_capacity AS reported_capacity,
    stats.total_arrivals,
    stats.total_nights,
    ROUND(stats.total_nights::NUMERIC / NULLIF(stats.total_capacity, 0), 2) AS utilization_rate
FROM core.country c
LEFT JOIN tourism.accommodation acc ON c.country_code = acc.country_code
LEFT JOIN (
    SELECT 
        country_code,
        SUM(capacity_beds) AS total_capacity,
        SUM(arrivals) AS total_arrivals,
        SUM(overnight_stays) AS total_nights
    FROM external.accommodation_statistics
    WHERE year = 2024
    GROUP BY country_code
) stats ON c.country_code = stats.country_code
GROUP BY c.country_name, stats.total_capacity, stats.total_arrivals, stats.total_nights
ORDER BY c.country_name;
```

### UC2: Analiza tržišta - Koje zemlje najveće koriste Sava koridor

```sql
SELECT 
    vs.market_name,
    vs.market_group,
    SUM(vs.arrivals) AS total_arrivals,
    SUM(vs.overnight_stays) AS total_nights,
    ROUND(AVG(vs.avg_length_of_stay), 2) AS avg_stay_days,
    COUNT(DISTINCT vs.country_code) AS countries_visited
FROM external.visitor_statistics vs
WHERE vs.year = 2024
  AND vs.country_code IN ('SI', 'HR', 'BA', 'RS')
GROUP BY vs.market_name, vs.market_group
ORDER BY total_arrivals DESC
LIMIT 20;
```

### UC3: Geospatial analiza - Udaljnost objekata od Save

```sql
SELECT 
    acc.name,
    acc.country_code,
    l.name AS location_name,
    ROUND(
        ST_Distance(
            l.geometry::geography,
            sava.geometry::geography
        ) / 1000, 2
    ) AS distance_to_sava_km,
    stats.monthly_arrivals,
    stats.occupancy_rate
FROM tourism.accommodation acc
JOIN core.location l ON acc.location_id = l.location_id
CROSS JOIN core.sava_river_reference sava
LEFT JOIN LATERAL (
    SELECT 
        AVG(arrivals) AS monthly_arrivals,
        AVG(occupancy_rate) AS occupancy_rate
    FROM external.accommodation_statistics
    WHERE country_code = acc.country_code
      AND year = 2024
) stats ON true
WHERE ST_DWithin(
    l.geometry::geography,
    sava.geometry::geography,
    50000  -- 50 km
)
ORDER BY distance_to_sava_km;
```

### UC4: Event impact analiza

```sql
SELECT 
    evt.name AS event_name,
    evt.event_date,
    c.country_name,
    evt.expected_attendance,
    vs.arrivals AS actual_arrivals,
    vs.overnight_stays,
    vs.market_name AS dominant_market
FROM tourism.event evt
JOIN core.country c ON evt.country_code = c.country_code
LEFT JOIN LATERAL (
    SELECT *
    FROM external.visitor_statistics
    WHERE country_code = evt.country_code
      AND year = EXTRACT(YEAR FROM evt.event_date)
      AND month = EXTRACT(MONTH FROM evt.event_date)
    ORDER BY arrivals DESC
    LIMIT 1
) vs ON true
WHERE evt.event_date BETWEEN '2024-06-01' AND '2024-09-30'
ORDER BY evt.event_date;
```

## Održavanje

### Refresh foreign tables (ako se shema promijeni)

```sql
-- Drop i ponovno uvezi foreign schema
DROP SCHEMA external CASCADE;
CREATE SCHEMA external;

IMPORT FOREIGN SCHEMA sava_tourism
    FROM SERVER sava_tourism_server
    INTO external;
```

### Provjera performansi

```sql
-- Provjeri vrijeme izvršavanja upita
EXPLAIN ANALYZE
SELECT * FROM external.accommodation_statistics
WHERE country_code = 'HR' AND year = 2024;

-- Provjeri FDW statistiku
SELECT * FROM pg_stat_user_tables
WHERE schemaname = 'external';
```

### Security audit

```sql
-- Provjeri tko ima pristup vanjskim tablicama
SELECT 
    grantee,
    table_schema,
    table_name,
    privilege_type
FROM information_schema.table_privileges
WHERE table_schema IN ('external', 'integration')
ORDER BY grantee, table_name;
```

## Sigurnost

### Best practices

1. **Read-only pristup**: Koristi korisnika s SELECT privilegijama
2. **Network security**: Konfiguriraj `pg_hba.conf` za dozvoljene hostove
3. **SSL konekcije**: Za produkciju koristi `sslmode='require'`
4. **Password management**: Koristi `.pgpass` umjesto hardcoded passworda
5. **Audit logging**: Omogući logging za FDW operacije

### SSL konfiguracija (produkcija)

```sql
ALTER SERVER sava_tourism_server
    OPTIONS (ADD sslmode 'require');

-- Ili za strožiju provjeru
ALTER SERVER sava_tourism_server
    OPTIONS (SET sslmode 'verify-full');
```

## Troubleshooting

### Problem: "FATAL: password authentication failed"

**Rješenje**:
1. Provjeri credentials u USER MAPPING
2. Provjeri `.pgpass` datoteku
3. Provjeri `pg_hba.conf` na vanjskoj bazi

### Problem: "permission denied for schema sava_tourism"

**Rješenje**:
```sql
-- Na sava_tourism_db bazi
GRANT USAGE ON SCHEMA sava_tourism TO savahub_fdw_user;
GRANT SELECT ON ALL TABLES IN SCHEMA sava_tourism TO savahub_fdw_user;
```

### Problem: Spori upiti preko FDW

**Rješenje**:
1. Koristi WHERE filtere da smanjis količinu podataka
2. Razmotri materijalizirane view-e za često korištene upite
3. Povećaj `work_mem` za FDW konekciju

```sql
-- Kreiraj materialized view
CREATE MATERIALIZED VIEW integration.mv_country_stats AS
SELECT * FROM integration.v_country_tourism_stats;

-- Refresh periodic
REFRESH MATERIALIZED VIEW integration.mv_country_stats;
```

### Problem: "server closed the connection unexpectedly"

**Rješenje**:
- Provjeri network konekciju između servera
- Provjeri firewall postavke
- Povećaj timeout: `ALTER SERVER sava_tourism_server OPTIONS (ADD connect_timeout '30');`

## Dodatne informacije

### Dokumentacija

- PostgreSQL FDW: https://www.postgresql.org/docs/current/postgres-fdw.html
- SAVA_HUB README: `README.md`
- SAVA_TOURISM_DB README: `/home/branimir/Documents/Projekti/Sava_2026/SAVA_TOURISM_DB/README.md`

### Kontakt i support

Za pitanja i probleme kreiraj issue ili kontaktiraj database administratora.

---

**Verzija**: 1.0  
**Datum**: 2026-01-15  
**Autor**: OpenCode / Branimir
