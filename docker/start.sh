#!/bin/sh
# Render start-up: prepare the database, then serve on Render's $PORT.
set -e
port="${PORT:-10000}"
sed -i "s/^Listen .*/Listen ${port}/" /etc/apache2/ports.conf
sed -i "s/<VirtualHost \*:.*>/<VirtualHost *:${port}>/" /etc/apache2/sites-available/000-default.conf

# Render generates a plain base64 key and provides the public address itself.
case "$APP_KEY" in
    ''|base64:*) ;;
    *) export APP_KEY="base64:${APP_KEY}" ;;
esac
export APP_URL="${APP_URL:-$RENDER_EXTERNAL_URL}"

php artisan package:discover
php artisan db:ensure-schema
php artisan migrate --force

php artisan optimize
chown -R www-data:www-data storage bootstrap/cache

exec apache2-foreground
