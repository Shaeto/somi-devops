#!/bin/sh
set -eu

echo "Проверка бинарников СОМИ..."
for bin in /usr/sbin/somid /usr/sbin/somiipcd /usr/sbin/somiworkd \
           /usr/sbin/somiauditd /usr/sbin/somiadmind /usr/sbin/somistatd; do
    if [ ! -x "$bin" ]; then echo "WARN: $bin не найден" >&2; fi
done

# Сидирование
if [ -d /opt/somi-var-lib-defaults ] && [ ! -f /var/lib/somi/conf/database.xml ]; then
    echo "PVC /var/lib/somi пуст — восстанавливаем заводские конфиги..."
    cp -a /opt/somi-var-lib-defaults/. /var/lib/somi/
    chown -R 10001:10001 /var/lib/somi
fi

# Runtime-каталоги
mkdir -p /var/somi /var/run/somi /var/run/somi-sock /var/log/somi /var/run/apache2
chown -R 10001:10001 /var/somi /var/run/somi /var/log/somi /var/run/apache2
chown -R somi:www-data /var/run/somi-sock
env

# Инициализация схемы БД внешнего PostgreSQL
if [ "${SOMI_INSTALL_SCHEMA:-0}" = "1" ] && [ -n "${PGHOST:-}" ] && [ -n "${PGUSER:-}" ]; then
    export PGHOST PGPORT="${PGPORT:-5432}"
    export PGUSER PGDATABASE="${PGDATABASE:-somi}"
    echo "Создание пользователя БД ${PGDATABASE} на ${PGHOST} и предоставление ему прав..."
    /usr/bin/psql template1 --variable=DATABASE=${PGDATABASE} -f /usr/share/somi/database/pgsql/0.01/000_init_pgsql.sql || true
    echo "Инициализация схемы БД ${PGDATABASE} на ${PGHOST}..."
    /usr/share/somi/database/schema.install -d "${PGDATABASE}" || echo "WARN: schema.install вернул ошибку" >&2
fi
