#!/bin/bash
# 竹 entrypoint: wait for DB -> create/upgrade schema -> (once) create admin
# and import initial articles -> hand over to Apache.
set -u

DB_HOST="${MW_DB_HOST:-db}"
DB_PORT="${MW_DB_PORT:-3306}"
DB_USER="${MW_DB_USER:-takewiki}"
DB_PASS="${MW_DB_PASSWORD:-}"
DB_NAME="${MW_DB_NAME:-takewiki}"

echo "[take] waiting for database ${DB_HOST}:${DB_PORT} ..."
for i in $(seq 1 60); do
  if php -r '
    $c = @new mysqli($argv[1], $argv[3], $argv[4], "", (int)$argv[2]);
    exit($c->connect_errno ? 1 : 0);' "$DB_HOST" "$DB_PORT" "$DB_USER" "$DB_PASS" 2>/dev/null; then
    echo "[take] database is up"
    break
  fi
  if [ "$i" = "60" ]; then echo "[take] ERROR: database not reachable"; exit 1; fi
  sleep 3
done

cd /var/www/html

# Create the database if the app user is allowed to, ignore failure
# (Railway MariaDB service pre-creates MW_DB_NAME via its own variable).
php -r '
  $c = @new mysqli($argv[1], $argv[3], $argv[4], "", (int)$argv[2]);
  if (!$c->connect_errno) { $c->query("CREATE DATABASE IF NOT EXISTS `".$argv[5]."`"); }' \
  "$DB_HOST" "$DB_PORT" "$DB_USER" "$DB_PASS" "$DB_NAME" 2>/dev/null || true

# Install / upgrade schema. update.php creates core tables on an empty DB
# when LocalSettings.php is present, and upgrades them afterwards.
echo "[take] running maintenance/update.php ..."
php maintenance/update.php --quick || { echo "[take] ERROR: update.php failed"; exit 1; }

# Admin account: only when both variables are provided (Railway only).
# The password itself is never written to disk or logs by this script.
if [ -n "${MW_ADMIN_USER:-}" ] && [ -n "${MW_ADMIN_PASSWORD:-}" ]; then
  echo "[take] ensuring admin account exists (createAndPromote)"
  php maintenance/createAndPromote.php --bureaucrat --sysop --force \
    "$MW_ADMIN_USER" "$MW_ADMIN_PASSWORD" || true
fi

# One-time import of the initial 10 articles + main page + Common.css.
FLAG="/var/www/html/images/.take-imported-v1"
if [ -f /opt/take/import.xml ] && [ ! -f "$FLAG" ]; then
  mkdir -p /var/www/html/images
  echo "[take] importing initial articles ..."
  if php maintenance/importDump.php /opt/take/import.xml; then
    php maintenance/rebuildrecentchanges.php || true
    touch "$FLAG"
    echo "[take] import done"
  else
    echo "[take] WARN: import failed, will retry on next start"
  fi
fi

chown -R www-data:www-data /var/www/html/images /var/www/html/cache 2>/dev/null || true

echo "[take] starting: $*"
exec docker-php-entrypoint "$@"
