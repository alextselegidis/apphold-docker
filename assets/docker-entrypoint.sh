#!/bin/bash

# -----------------------------------------------------------------------------
# Apphold - Remote Software Telemetry
#
# @package     Apphold
# @author      A.Tselegidis <alextselegidis@gmail.com>
# @copyright   Copyright (c) Alex Tselegidis
# @license     https://opensource.org/licenses/GPL-3.0 - GPLv3
# @link        https://apphold.org
# -----------------------------------------------------------------------------

##
# Set up the currently cloned Apphold build.
#
# This script generates the Laravel .env file from Docker environment variables, runs required artisan
# commands, and starts Apache.
#
# Usage:
#
#  ./docker-entrypoint.sh
#

set -e

ENV_FILE=/var/www/html/.env

# Generate application key if not set

if [ -z "$APP_KEY" ]; then
    APP_KEY="base64:$(openssl rand -base64 32)"
    export APP_KEY
fi

# Generate .env from Docker environment variables

cat <<EOF > "$ENV_FILE"
APP_NAME=${APP_NAME:-Apphold}
APP_ENV=${APP_ENV:-production}
APP_KEY=${APP_KEY:-}
APP_DEBUG=${APP_DEBUG:-false}
APP_URL=${APP_URL:-http://localhost}

LOG_CHANNEL=${LOG_CHANNEL:-stack}
LOG_LEVEL=${LOG_LEVEL:-error}

DB_CONNECTION=${DB_CONNECTION:-mysql}
DB_HOST=${DB_HOST:-db}
DB_PORT=${DB_PORT:-3306}
DB_DATABASE=${DB_DATABASE:-apphold}
DB_USERNAME=${DB_USERNAME:-root}
DB_PASSWORD=${DB_PASSWORD:-secret}

BROADCAST_DRIVER=${BROADCAST_DRIVER:-log}
CACHE_DRIVER=${CACHE_DRIVER:-file}
FILESYSTEM_DISK=${FILESYSTEM_DISK:-local}
QUEUE_CONNECTION=${QUEUE_CONNECTION:-sync}
SESSION_DRIVER=${SESSION_DRIVER:-file}
SESSION_LIFETIME=${SESSION_LIFETIME:-120}

MEMCACHED_HOST=${MEMCACHED_HOST:-127.0.0.1}

REDIS_HOST=${REDIS_HOST:-127.0.0.1}
REDIS_PASSWORD=${REDIS_PASSWORD:-null}
REDIS_PORT=${REDIS_PORT:-6379}

MAIL_MAILER=${MAIL_MAILER:-smtp}
MAIL_HOST=${MAIL_HOST:-mailpit}
MAIL_PORT=${MAIL_PORT:-1025}
MAIL_USERNAME=${MAIL_USERNAME:-null}
MAIL_PASSWORD=${MAIL_PASSWORD:-null}
MAIL_ENCRYPTION=${MAIL_ENCRYPTION:-null}
MAIL_FROM_ADDRESS=${MAIL_FROM_ADDRESS:-hello@example.com}
MAIL_FROM_NAME=${MAIL_FROM_NAME:-Apphold}
EOF

chown www-data:www-data "$ENV_FILE"

# Ensure Laravel directories have correct permissions

chown -R www-data:www-data /var/www/html/storage /var/www/html/bootstrap/cache
chmod -R 775 /var/www/html/storage /var/www/html/bootstrap/cache

# Wait for database to be ready

DB_READY=0
for i in $(seq 1 30); do
    php -r "new PDO('mysql:host=${DB_HOST:-db};port=${DB_PORT:-3306}', '${DB_USERNAME:-root}', '${DB_PASSWORD:-secret}');" 2>/dev/null && DB_READY=1 && break
    echo "Waiting for database... (attempt $i/30)"
    sleep 2
done

if [ "$DB_READY" -ne 1 ]; then
    echo "Error: Could not connect to database after 30 attempts." >&2
    exit 1
fi

# Run database migrations

php artisan migrate --force --no-interaction

# Create the storage symlink

php artisan storage:link --force --no-interaction 2>/dev/null || true

# Cache configuration for performance

php artisan config:cache --no-interaction
php artisan route:cache --no-interaction
php artisan view:cache --no-interaction

# Start Apache

apache2-foreground
