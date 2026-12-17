#!/bin/sh
# One-shot SQL worker: executes SQL_B64 (base64 SQL, no secrets) against
# $TARGET_DB_URL, prints results, then idles so logs stay readable.
set -u
echo "$SQL_B64" | base64 -d > /tmp/q.sql
psql "$TARGET_DB_URL" -v ON_ERROR_STOP=1 -At -f /tmp/q.sql
echo "TEMP_SQL_DONE rc=$?"
sleep 3600
