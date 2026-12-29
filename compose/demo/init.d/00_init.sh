#!/usr/bin/sh

# инициализация демонстрационной среды СОМИ

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# серийный номер устройства
/usr/bin/echo "00000001" > /var/lib/somi/serial
/usr/bin/chown somi:somi /var/lib/somi/serial
/usr/bin/echo "name=demo box" > /var/lib/somi/registration
/usr/bin/chown somi:somi /var/lib/somi/registration

# уведомления о демо режиме
cp -f ${SCRIPT_DIR}/login_notice.en.md /var/lib/somi/conf/login_notice.en.md
/usr/bin/chown somi:somi /var/lib/somi/conf/login_notice.en.md
cp -f ${SCRIPT_DIR}/login_notice.ru.md /var/lib/somi/conf/login_notice.ru.md
/usr/bin/chown somi:somi /var/lib/somi/conf/login_notice.ru.md

# прописываем параметры доступа ядра хранения до базы данных (переменные переданы из compose)
/usr/bin/somi-cli "/property/storagesDatabaseConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@/${PGDATABASE}?host=${PGHOST}'"

# прописываем параметры доступа механизма KeyValue до базы данных (переменные переданы из compose)
/usr/bin/somi-cli "/property/keyValuesConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@/${PGDATABASE}?host=${PGHOST}'"

# чтобы не пугать внешнюю инфраструктуру
exit 0
