#!/bin/bash
# savahub_backup.sh
# Automatski backup SavaHub baze podataka
# Korištenje: ./savahub_backup.sh

set -e  # Exit on any error

# ============================================================================
# Konfiguracija
# ============================================================================

DB_NAME="savahub"
DB_USER="${PGUSER:-postgres}"
# Backup dir is relative to script location
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="${BACKUP_DIR:-$SCRIPT_DIR/backups}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS=30  # Briši backup-e starije od 30 dana

# ============================================================================
# Kreiraj backup direktorij ako ne postoji
# ============================================================================

mkdir -p "$BACKUP_DIR"

# ============================================================================
# Backup funkcije
# ============================================================================

echo "========================================"
echo "SavaHub Database Backup"
echo "========================================"
echo "Datum: $(date)"
echo "Baza: $DB_NAME"
echo "Direktorij: $BACKUP_DIR"
echo ""

# 1) Kompletni backup (struktura + podaci) - custom format
echo "[1/4] Kreiram kompletni backup..."
FULL_BACKUP="$BACKUP_DIR/savahub_full_$TIMESTAMP.dump"
pg_dump -U "$DB_USER" -d "$DB_NAME" -F c -f "$FULL_BACKUP"
echo "Spremljeno: $FULL_BACKUP"
echo "  Veličina: $(du -h "$FULL_BACKUP" | cut -f1)"

# 2) Backup strukture (samo DDL)
echo ""
echo "[2/4] Kreiram backup strukture..."
SCHEMA_BACKUP="$BACKUP_DIR/savahub_schema_$TIMESTAMP.sql"
pg_dump -U "$DB_USER" -d "$DB_NAME" -s -f "$SCHEMA_BACKUP"
echo "Spremljeno: $SCHEMA_BACKUP"
echo "  Veličina: $(du -h "$SCHEMA_BACKUP" | cut -f1)"

# 3) Backup samo podataka
echo ""
echo "[3/4] Kreiram backup podataka..."
DATA_BACKUP="$BACKUP_DIR/savahub_data_$TIMESTAMP.sql"
pg_dump -U "$DB_USER" -d "$DB_NAME" -a -f "$DATA_BACKUP"
echo "Spremljeno: $DATA_BACKUP"
echo "  Veličina: $(du -h "$DATA_BACKUP" | cut -f1)"

# 4) Komprimiraj SQL fajlove (ostavi .dump nekomprimiran za brzi restore)
echo ""
echo "[4/4] Kompresiram SQL backup-e..."
gzip -f "$SCHEMA_BACKUP"
gzip -f "$DATA_BACKUP"
echo "Kompresija završena"

# ============================================================================
# Brisanje starih backup-a
# ============================================================================

echo ""
echo "Brišem backup-e starije od $RETENTION_DAYS dana..."
find "$BACKUP_DIR" -name "savahub_*" -type f -mtime +$RETENTION_DAYS -delete
echo "Cleanup završen"

# ============================================================================
# Sažetak
# ============================================================================

echo ""
echo "========================================"
echo "Backup završen uspješno!"
echo "========================================"
echo ""
echo "Dostupni backup-i:"
ls -lh "$BACKUP_DIR"/savahub_*$TIMESTAMP* 2>/dev/null || echo "(nema backup-a s ovim timestampom)"

echo ""
echo "Ukupna veličina svih backup-a:"
du -sh "$BACKUP_DIR"

echo ""
echo "========================================"
echo "Za restore:"
echo "  Kompletni:  pg_restore -U $DB_USER -d $DB_NAME -c $FULL_BACKUP"
echo "  Struktura:  gunzip -c ${SCHEMA_BACKUP}.gz | psql -U $DB_USER -d $DB_NAME"
echo "  Podaci:     gunzip -c ${DATA_BACKUP}.gz | psql -U $DB_USER -d $DB_NAME"
echo "========================================"
