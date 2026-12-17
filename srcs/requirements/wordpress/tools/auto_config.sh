#!/bin/sh
set -e

WP_PATH=/var/www/wordpress
DB_PASSWORD="$(cat /run/secrets/db_password)"
WP_ADMIN_PASSWORD="$(cat /run/secrets/wp_admin_password)"
WP_USER_PASSWORD="$(cat /run/secrets/wp_user_password)"

i=0
until MYSQL_PWD="${DB_PASSWORD}" mariadb -h mariadb -u "${SQL_USER}" \
        "${SQL_DATABASE}" -e "SELECT 1" > /dev/null 2>&1; do
    i=$((i + 1))
    [ "$i" -ge 60 ] && { echo "database not reachable" >&2; exit 1; }
    sleep 1
done

if [ ! -f "${WP_PATH}/wp-load.php" ]; then
    wp core download --allow-root --path="${WP_PATH}"
fi

if [ ! -f "${WP_PATH}/wp-config.php" ]; then
    wp config create --allow-root --path="${WP_PATH}" \
        --dbname="${SQL_DATABASE}" \
        --dbuser="${SQL_USER}" \
        --dbpass="${DB_PASSWORD}" \
        --dbhost=mariadb:3306
fi

if ! wp core is-installed --allow-root --path="${WP_PATH}"; then
    wp core install --allow-root --path="${WP_PATH}" \
        --url="https://${DOMAIN_NAME}" \
        --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email
fi

if ! wp user get "${WP_USER}" --allow-root --path="${WP_PATH}" > /dev/null 2>&1; then
    wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
        --user_pass="${WP_USER_PASSWORD}" \
        --role=author \
        --allow-root --path="${WP_PATH}"
fi

chown -R www-data:www-data "${WP_PATH}"
mkdir -p /run/php

exec "php-fpm${PHP_VERSION}" -F
