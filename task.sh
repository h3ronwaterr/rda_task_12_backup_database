
#!/usr/bin/env bash
set -euo pipefail

: "${DB_USER:?DB_USER is not set}"
: "${DB_PASSWORD:?DB_PASSWORD is not set}"

export MYSQL_PWD="$DB_PASSWORD"
umask 077

BACKUP_DIR="$HOME/mysql-backups"
mkdir -p "$BACKUP_DIR"

# Full backup and reserve restoration
mysqldump -u "$DB_USER" --no-tablespaces --set-gtid-purged=OFF ShopDB > "$BACKUP_DIR/full.sql"

mysql -u "$DB_USER" -e "DROP DATABASE IF EXISTS ShopDBReserve; CREATE DATABASE ShopDBReserve;"
mysql -u "$DB_USER" ShopDBReserve < "$BACKUP_DIR/full.sql"

# Data-only backup
mysqldump -u "$DB_USER" --no-tablespaces --set-gtid-purged=OFF --no-create-info --skip-triggers --skip-add-locks --skip-disable-keys ShopDB > "$BACKUP_DIR/data.sql"

# Find every production table
TABLES=$(mysql -u "$DB_USER" --batch --skip-column-names -e "
SELECT TABLE_NAME
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ShopDB'
AND TABLE_TYPE = 'BASE TABLE';
")

# Clear corresponding development tables, preserving schema
{
    echo "SET FOREIGN_KEY_CHECKS=0;"

    while IFS= read -r table; do
        [[ -n "$table" ]] || continue
        escaped="${table//\`/\`\`}"
        printf 'DELETE FROM `%s`;\n' "$escaped"
    done <<< "$TABLES"

    echo "SET FOREIGN_KEY_CHECKS=1;"
} | mysql -u "$DB_USER" ShopDBDevelopment

# Restore fresh data
mysql -u "$DB_USER" ShopDBDevelopment < "$BACKUP_DIR/data.sql"

echo "Backup and restore completed successfully!"

