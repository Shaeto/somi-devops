#!/usr/bin/sh
set -eu

if [ -f /var/lib/somi/.somi_initialized ]; then
  exit 0
fi

# инициализация базовых параметров среды СОМИ

# серийный номер устройства
if [ ! -f /var/lib/somi/serial ]; then
  /usr/bin/echo "00000001" >/var/lib/somi/serial
  /usr/bin/chown somi:somi /var/lib/somi/serial
fi

if [ ! -f /var/lib/somi/registration ]; then
  /usr/bin/echo "name=DICOM Router" >/var/lib/somi/registration
  /usr/bin/chown somi:somi /var/lib/somi/registration
fi

# прописываем параметры доступа ядра хранения до базы данных (переменные переданы из compose)
/usr/bin/somi-cli "/property/storagesDatabaseConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@/${PGDATABASE}?host=${PGHOST}'"

# прописываем параметры доступа механизма KeyValue до базы данных (переменные переданы из compose)
/usr/bin/somi-cli "/property/keyValuesConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@/${PGDATABASE}?host=${PGHOST}'"
