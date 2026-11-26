#!/usr/bin/env sh
set -eu
: "${BACKUP_RECIPIENT:?defina BACKUP_RECIPIENT (chave age)}"
stamp=$(date -u +%Y%m%dT%H%M%SZ)
mkdir -p /var/backups/sbsdesk
docker compose --env-file .env exec -T postgres pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" | age -r "$BACKUP_RECIPIENT" > "/var/backups/sbsdesk/$stamp.sql.age"
find /var/backups/sbsdesk -name '*.age' -mtime +35 -delete
