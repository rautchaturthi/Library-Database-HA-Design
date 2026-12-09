#!/usr/bin/env bash
set -euo pipefail

# Configure these values for the backup host. Use a protected MySQL option file,
# e.g. ~/.my.cnf (chmod 600), rather than putting a password on the command line.
DB_NAME="${DB_NAME:-library_db}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/library-db}"
STAMP="$(date +%Y%m%d_%H%M%S)"
mkdir -p "$BACKUP_DIR"
umask 077

OUT="$BACKUP_DIR/${DB_NAME}_${STAMP}.sql.gz"
mysqldump --defaults-extra-file="${MYSQL_DEFAULTS_FILE:-$HOME/.my.cnf}" \\
  --single-transaction --routines --triggers --events \\
  --set-gtid-purged=ON "$DB_NAME" | gzip -c > "$OUT"

test -s "$OUT"
gzip -t "$OUT"
echo "Backup created and verified: $OUT"
