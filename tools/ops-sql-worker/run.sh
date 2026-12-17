#!/bin/sh
# One-shot SQL worker: executes SQL_B64 (base64 SQL, no secrets) against
# $TARGET_DB_URL, prints results, then idles so logs stay readable.
# If TARGET_DB_URL is empty, it is composed from DB_USER/DB_PASS/DB_HOST/
# DB_PORT/DB_NAME parts (Railway variable references).
set -u
if [ -z "${TARGET_DB_URL:-}" ]; then
  TARGET_DB_URL="postgresql://${DB_USER}:${DB_PASS}@${DB_HOST}:${DB_PORT:-5432}/${DB_NAME}"
fi
echo "$SQL_B64" | base64 -d > /tmp/q.sql
psql "$TARGET_DB_URL" -v ON_ERROR_STOP=1 -At -f /tmp/q.sql
echo "TEMP_SQL_DONE rc=$?"
sleep 3600
