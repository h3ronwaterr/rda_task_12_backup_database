#!/usr/bin/env bash
set -euo pipefail

: "${DB_USER:?DB_USER is not set}"
: "${DB_PASSWORD:?DB_PASSWORD is not set}"

export MYSQL_PWD="$DB_PASSWORD"
umask 077

BACKUP_DIR="$HOME/mysql-backups"
mkdir -p "$BACKUP_DIR"

# Full backup of production
mysqldump -u "$DB_USER" --no-tablespaces --set-gtid-purged=OFF ShopDB > "$BACKUP_DIR/full.sql"

# Recreate reserve database
mysql -u "$DB_USER" -e "DROP DATABASE IF EXISTS ShopDBReserve; CREATE DATABASE ShopDBReserve;"

# Restore full backup
mysql -u "$DB_USER" ShopDBReserve < "$BACKUP_DIR/full.sql"

# Backup data without schema
mysqldump -u "$DB_USER" --no-tablespaces --set-gtid-purged=OFF --no-create-info --insert-ignore --skip-triggers --skip-add-locks --skip-disable-keys ShopDB > "$BACKUP_DIR/data.sql"

# Restore data to development
mysql -u "$DB_USER" ShopDBDevelopment < "$BACKUP_DIR/data.sql"

echo "Backup and restore completed successfully!"
