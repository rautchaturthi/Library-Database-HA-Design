#!/usr/bin/env bash
set -euo pipefail

# Run on the replica. MYSQL_DEFAULTS_FILE should be a protected option file
# containing credentials. Requires mysql client and MySQL 8.0.
OPT="${MYSQL_DEFAULTS_FILE:-$HOME/.my.cnf}"
STATUS="$(mysql --defaults-extra-file="$OPT" --batch --raw -e 'SHOW REPLICA STATUS\\G')"

io="$(printf '%s\\n' "$STATUS" | awk -F': ' '/Replica_IO_Running:/ {print $2; exit}')"
sql="$(printf '%s\\n' "$STATUS" | awk -F': ' '/Replica_SQL_Running:/ {print $2; exit}')"
lag="$(printf '%s\\n' "$STATUS" | awk -F': ' '/Seconds_Behind_Source:/ {print $2; exit}')"

printf 'Replica_IO_Running=%s\\nReplica_SQL_Running=%s\\nSeconds_Behind_Source=%s\\n' \\
  "${io:-UNKNOWN}" "${sql:-UNKNOWN}" "${lag:-NULL}"

if [[ "$io" != "Yes" || "$sql" != "Yes" || -z "$lag" || "$lag" == "NULL" ]]; then
  echo "CRITICAL: replication is stopped or lag is unknown" >&2
  exit 2
fi
if (( lag > 30 )); then
  echo "WARNING: replication lag exceeds 30 seconds" >&2
  exit 1
fi
echo "OK: replica threads are running and lag is within 30 seconds"
