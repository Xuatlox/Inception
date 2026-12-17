#!/bin/sh
set -e

SQL_PASSWORD="$(cat /run/secrets/db_password)"
SQL_ROOT_PASSWORD="$(cat /run/secrets/db_root_password)"

mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld
chown -R mysql:mysql /var/lib/mysql

if [ ! -d /var/lib/mysql/mysql ]; then
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql > /dev/null
fi

if [ ! -d "/var/lib/mysql/${SQL_DATABASE}" ]; then
    mysqld --user=mysql --skip-networking &
    pid=$!

    i=0
    until mysqladmin ping --silent; do
        i=$((i + 1))
        [ "$i" -ge 30 ] && { echo "mariadb did not start" >&2; exit 1; }
        sleep 1
    done

    mysql <<SQL
CREATE DATABASE \`${SQL_DATABASE}\`;
CREATE USER '${SQL_USER}'@'%' IDENTIFIED BY '${SQL_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${SQL_DATABASE}\`.* TO '${SQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${SQL_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
SQL

    MYSQL_PWD="${SQL_ROOT_PASSWORD}" mysqladmin -u root shutdown
    wait "$pid"
fi

exec mysqld --user=mysql
