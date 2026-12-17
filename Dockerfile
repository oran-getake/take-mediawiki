# 竹 (Take) — MediaWiki public edition
# Based on the official MediaWiki image (LTS 1.43, bundles VisualEditor).
FROM mediawiki:1.43

# Extra PHP extensions commonly needed by VisualEditor / image handling are
# already in the official image (intl, mbstring, gd, apcu). Add curl tooling
# only for the DB wait loop fallback.
RUN apt-get update \
 && apt-get install -y --no-install-recommends default-mysql-client \
 && rm -rf /var/lib/apt/lists/*

# The 1.43 image can ship with more than one Apache MPM enabled, which makes
# apache2-foreground die with AH00534 ("More than one MPM loaded").
# mod_php requires mpm_prefork only.
RUN a2dismod mpm_event mpm_worker 2>/dev/null || true; \
    a2enmod mpm_prefork

# Site configuration (environment-driven; no secrets in this file)
COPY mediawiki/LocalSettings.php /var/www/html/LocalSettings.php
COPY mediawiki/take-logo.svg /var/www/html/take-logo.svg

# Initial content (10 sample articles + main page + Common.css), imported
# once by the entrypoint and guarded by a flag file on the images volume.
COPY articles/import.xml /opt/take/import.xml

COPY scripts/docker-entrypoint-take.sh /usr/local/bin/docker-entrypoint-take.sh
RUN chmod +x /usr/local/bin/docker-entrypoint-take.sh

ENTRYPOINT ["/usr/local/bin/docker-entrypoint-take.sh"]
CMD ["apache2-foreground"]
