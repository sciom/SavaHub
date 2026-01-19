# SAVA_HUB Quick Reference

## Brzi start

```bash
# Nova instalacija
psql -d savahub -f savahub_schema.sql
psql -d savahub -f savahub_patch.sql
psql -d savahub -f savahub_patch2.sql
psql -d savahub -f savahub_seed.sql

# Reset postojeće baze
psql -d savahub -f savahub_reset.sql

# Prošireni sadržaj (opcionalno)
psql -d savahub -f savahub_extended_seed.sql
psql -d savahub -f savahub_analytics_views.sql

# Integracija s SAVA_TOURISM_DB (opcionalno)
psql -d savahub -f savahub_fdw_integration.sql
```

## Osnovni upiti

```sql
-- Pregled svih država
SELECT * FROM core.country;

-- Svi aktivni smještaji
SELECT * FROM tourism.accommodation WHERE status = 'active';

-- Mjesečne statistike smještaja
SELECT * FROM tourism.v_monthly_nights;

-- Marine po državama
SELECT country_code, COUNT(*) FROM nautical.marina GROUP BY country_code;

-- Biciklističke rute s duljinom
SELECT name, country_code, ROUND(ST_Length(geometry::geography)/1000, 2) AS km
FROM cycling.route;

-- Atrakcije s udaljenošću od Save
SELECT name, country_code, ROUND(distance_to_sava_km, 2) AS dist_km
FROM tourism.attraction
ORDER BY distance_to_sava_km;
```

## Najčešće funkcije

```sql
-- Kreiraj particiju za mjesec
SELECT core.create_monthly_partition('nautical', 'vessel_position', 2026, 3);

-- Provjeri audit log
SELECT * FROM audit.change_log ORDER BY changed_at DESC LIMIT 10;

-- Ažuriraj udaljenost od Save
UPDATE core.location SET geometry = ST_SetSRID(ST_Point(lng, lat), 4326);
-- Trigger automatski ažurira distance_to_sava_km
```

## FDW integracija (ako je instalirana)

```sql
-- Pristup vanjskim tablicama
SELECT * FROM external.accommodation_statistics WHERE country_code = 'HR';

-- Unified view-i
SELECT * FROM integration.v_country_tourism_stats;
SELECT * FROM integration.v_accommodation_comparison;

-- Export statistika
SELECT * FROM integration.export_monthly_stats('HR', 2024, 7);
```

## Ključne sheme

- **core** - države, admin jedinice, lokacije, Sava referenca
- **tourism** - smještaj, atrakcije, eventi, statistike
- **nautical** - marine, plovila, pozicije
- **cycling** - rute, brojači, očitanja
- **reference** - SBTCS klasifikacija
- **audit** - change log, import log
- **external** - foreign tablice iz SAVA_TOURISM_DB (ako FDW)
- **integration** - unified view-i (ako FDW)

## Backup i restore

```bash
# Full backup
pg_dump -U postgres -d savahub -F c -f savahub_$(date +%Y%m%d).dump

# Restore
pg_restore -U postgres -d savahub -c savahub_20260115.dump

# Automatski backup (dnevno u 2:00)
chmod +x savahub_backup.sh
# Dodaj u crontab: 0 2 * * * /putanja/savahub_backup.sh
```

## Troubleshooting

```sql
-- Provjeri ekstenzije
SELECT extname FROM pg_extension WHERE extname IN ('postgis', 'uuid-ossp');

-- Provjeri sheme
SELECT nspname FROM pg_namespace WHERE nspname LIKE '%tourism%' OR nspname LIKE '%core%';

-- Provjeri tablice u shemi
SELECT tablename FROM pg_tables WHERE schemaname = 'tourism';

-- Provjeri view-e
SELECT viewname FROM pg_views WHERE schemaname = 'tourism';

-- Provjeri foreign tablice (ako FDW)
SELECT foreign_table_name FROM information_schema.foreign_tables WHERE foreign_table_schema = 'external';
```

## Dokumentacija

- **README.md** - Kompletna dokumentacija instalacije i održavanja
- **FDW_INTEGRATION_README.md** - Detaljna dokumentacija FDW integracije
- **Isporuka_V_eng.tex** - Tehnička specifikacija (LaTeX)

## Kontakt

Projekt: SAVA_HUB Database  
Verzija: 1.0  
Datum: Siječanj 2026
