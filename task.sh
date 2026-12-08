#! /bin/bash
set -euo pipefail

# Read credentials from environment variables
: "${DB_USER:?DB_USER is not set}"
: "${DB_PASSWORD:?DB_PASSWORD is not set}"

export MYSQL_PWD="$DB_PASSWORD"

BACKUP_DIR="$HOME/mysql-backups"
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

# Full backup of ShopDB
mysqldump -u "$DB_USER" --no-tablespaces \
    --set-gtid-purged=OFF ShopDB > "$BACKUP_DIR/full.sql"

# Restore full backup to ShopDBReserve
mysql -u "$DB_USER" ShopDBReserve < "$BACKUP_DIR/full.sql"

# Backup only data, without table structure
mysqldump -u "$DB_USER" --no-tablespaces \
    --set-gtid-purged=OFF --no-create-info \
    --skip-triggers --skip-add-locks --skip-disable-keys \
    ShopDB > "$BACKUP_DIR/data.sql"

# Restore data to ShopDBDevelopment
mysql -u "$DB_USER" ShopDBDevelopment < "$BACKUP_DIR/data.sql"

echo "Backup and restore completed successfully!"
