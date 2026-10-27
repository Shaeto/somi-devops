#!/bin/sh
# =====================================================================
# docker-entrypoint.sh — подготовка перед стартом supervisord
#  1) проверка наличия бинарников и конфигов (быстрая диагностика)
#  2) сидирование /var/lib/somi: если PVC смонтирован и пуст —
#     восстанавливаем заводские конфиги из /opt/somi-var-lib-defaults
#     (иначе conffiles из пакета скрыты пустым томом)
#  3) runtime-каталоги: /var/somi, /var/run/somi, /var/log/somi.
#     Внутреннее деление (storages, events, stat и т.д.) процессы
#     СОМИ создают сами — ничего вручную не создаём.
#  4) (опционально) установка схемы БД на внешнем PostgreSQL
#  5) exec supervisord — сигналы SIGTERM приходят прямо в supervisord
# =====================================================================
set -eu

echo "Проверка бинарников СОМИ..."
for bin in /usr/sbin/somid /usr/sbin/somiipcd /usr/sbin/somiworkd \
           /usr/sbin/somiauditd /usr/sbin/somiadmind /usr/sbin/somistatd; do
    if [ ! -x "$bin" ]; then
        echo "WARN: $bin не найден" >&2
    fi
done

# --- Сидирование /var/lib/somi при пустом PVC ------------------------
if [ -d /opt/somi-var-lib-defaults ] && [ ! -f /var/lib/somi/conf/database.xml ]; then
    echo "PVC /var/lib/somi пуст — восстанавливаем заводские конфиги..."
    cp -a /opt/somi-var-lib-defaults/. /var/lib/somi/
    chown -R 10001:10001 /var/lib/somi 2>/dev/null || true
fi

# --- Runtime-каталоги (без внутренней структуры данных) --------------
mkdir -p /var/somi /var/run/somi /var/run/somi/session/php /var/log/somi \
         /var/run/apache2 2>/dev/null || true

# --- (опционально) установка схемы БД на внешнем PostgreSQL ----------
# Включается переменной SOMI_INSTALL_SCHEMA=1 в окружении контейнера.
# Требуются переменные PGHOST, PGUSER, PGPASSWORD, PGDATABASE.
if [ "${SOMI_INSTALL_SCHEMA:-0}" = "1" ] && [ -n "${PGHOST:-}" ] && [ -n "${PGUSER:-}" ]; then
    export PGHOST PGPORT="${PGPORT:-5432}"
    export PGUSER PGDATABASE="${PGDATABASE:-somi}"
    echo "Создание пользователя БД ${PGDATABASE} на ${PGHOST} и предоставление ему прав..."
    /usr/bin/psql template1 --variable=DATABASE=${PGDATABASE} -f \
        /usr/share/somi/database/pgsql/0.01/000_init_pgsql.sql || true
    echo "Инициализация схемы БД ${PGDATABASE} на ${PGHOST}..."
    /usr/share/somi/database/schema.install -d "${PGDATABASE}" || \
        echo "WARN: schema.install вернул ошибку — если база уже инициализирована, это нормально" >&2
fi

INIT_DIR="/docker-entrypoint-init.d"
if [ -d "$INIT_DIR" ]; then
    echo "=== Запуск скриптов инициализации из $INIT_DIR ==="
    for file in "$INIT_DIR"/*.sh; do
        if [ -f "$file" ]; then
            echo "--> Запуск $file..."
            sh "$file"
            echo "--> Завершено: $file (Код возврата: $?)"
            echo "------------------------------------"
        fi
    done
fi

# Все дальнейшие шаги — от имени пользователя СОМИ (UID 10001)
if [ "$(id -u)" = "0" ]; then
    exec setpriv --reuid=10001 --regid=10001 --clear-groups \
        supervisord -n -c "$SUPERVISOR_CONFIG"
fi

exec supervisord -n -c "$SUPERVISOR_CONFIG"
