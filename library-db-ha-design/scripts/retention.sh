#!/usr/bin/env bash
set -euo pipefail

# Example daily-file retention: keep 30 days locally.
# Weekly/monthly archive retention should be implemented in the backup
# repository/object-store lifecycle policy (4 weekly + 6 monthly copies).
BACKUP_DIR="${BACKUP_DIR:-/var/backups/library-db}"
find "$BACKUP_DIR" -type f -name '*.sql.gz' -mtime +30 -print -delete
echo "Removed local backup files older than 30 days from $BACKUP_DIR"
