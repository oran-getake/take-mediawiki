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

# Fresh-install bootstrap: update.php in MW 1.43 cannot create the very
# first tables when LocalSettings.php is already present (its settings
# validation touches MessageCache -> the `page` table before any table
# exists, and dies with DBQueryError 1146). So on an empty DB, apply the
# generated core schema first, then let update.php upgrade / add the rest.
HAS_PAGE=$(php -r '
  $c = @new mysqli($argv[1], $argv[3], $argv[4], $argv[5], (int)$argv[2]);
  if ($c->connect_errno) { echo "0"; exit; }
  $r = $c->query("SELECT COUNT(*) AS n FROM information_schema.tables WHERE table_schema = \"".$argv[5]."\" AND table_name = \"page\"");
  $row = $r ? $r->fetch_assoc() : null; echo $row ? $row["n"] : "0";' \
  "$DB_HOST" "$DB_PORT" "$DB_USER" "$DB_PASS" "$DB_NAME" 2>/dev/null || echo "0")
if [ "$HAS_PAGE" = "0" ]; then
  echo "[take] empty DB detected: applying generated core schema ..."
  SCHEMA=""
  for cand in maintenance/tables-generated.sql maintenance/mysql/tables-generated.sql; do
    if [ -f "$cand" ]; then SCHEMA="$cand"; break; fi
  done
  if [ -n "$SCHEMA" ]; then
    MYSQL_PWD="$DB_PASS" mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" "$DB_NAME" < "$SCHEMA" \
      || { echo "[take] ERROR: schema apply failed"; exit 1; }
    echo "[take] core schema applied from $SCHEMA"
  else
    echo "[take] WARN: tables-generated.sql not found in image, relying on update.php"
  fi
fi

# Install / upgrade schema (extension tables, site stats, migrations).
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

# Apache MPM guard (runtime, in case the build-time a2dismod did not stick):
# mod_php needs exactly one MPM (prefork). Log what is enabled, then remove
# any event/worker MPM symlinks before handing over to Apache.
echo "[take] MPM modules enabled: $(ls /etc/apache2/mods-enabled/ 2>/dev/null | grep -i mpm | tr '\n' ' ')"
rm -f /etc/apache2/mods-enabled/mpm_event.conf /etc/apache2/mods-enabled/mpm_event.load \
      /etc/apache2/mods-enabled/mpm_worker.conf /etc/apache2/mods-enabled/mpm_worker.load
a2enmod mpm_prefork >/dev/null 2>&1 || true
echo "[take] MPM modules after fix: $(ls /etc/apache2/mods-enabled/ 2>/dev/null | grep -i mpm | tr '\n' ' ')"

echo "[take] starting: $*"
exec docker-php-entrypoint "$@"
