#!/usr/bin/sh

# инициализация демонстрационной среды СОМИ

SCRIPT_DIR=$(dirname "$(readlink -f "$0")")

# серийный номер устройства
/usr/bin/echo "00000001" > /var/lib/somi/serial
/usr/bin/chown somi:somi /var/lib/somi/serial
/usr/bin/echo "name=demo box" > /var/lib/somi/registration
/usr/bin/chown somi:somi /var/lib/somi/registration

# прописываем параметры доступа ядра хранения до базы данных (переменные переданы из compose)
/usr/bin/somi-cli "/property/storagesDatabaseConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@${PGHOST}:${PGPORT}/${PGDATABASE}'"

# прописываем параметры доступа механизма KeyValue до базы данных (переменные переданы из compose)
/usr/bin/somi-cli "/property/keyValuesConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@${PGHOST}:${PGPORT}/${PGDATABASE}'"

# пользователь admin уже есть ?
if ! /usr/bin/somi-cli "/identity/user find name='admin'" ; then
  # отключаем строгую политику проверки пароля
  /usr/bin/somi-cli "/auth/password/policy set value=any"

  # нет, добавляем демонстрационного администратора и выключаем у него флаг необходимости смены пароля при первом заходе
  /usr/bin/somi-cli "/identity/user add name='admin' enabled=yes fullname='Administrator' email='info@novoscript.ru' require-change-password=no password=demo"
fi

# группа Administrators уже есть ?
if ! /usr/bin/somi-cli "/identity/user find name='admin'" ; then
  # нет, добавляем группу для демонстрационных администраторов
  /usr/bin/somi-cli "/identity/group add name='Administrators' enabled=yes members=( 'admin' ) roles=('somi.write')"
fi

# конфигурируем хранилище для данных, если оно отсутствует
/usr/bin/somi-cli "/storage find name=default" >/dev/null 2>&1 || /usr/bin/somi-cli "/storage add name=default type=standard enabled=yes quota-size=1G"

# добавляем сценарий автоматизации - анонимизация входящий DICOM исследований
/usr/bin/somi-cli "/automation/process find comment='demo-dicom-study-deid'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/automation/process add comment='demo-dicom-study-deid' enabled=yes action=@${SCRIPT_DIR}/simple-demo-gen-name.scn trigger=urn:somi:dicom:storage:object src-address=dicom://*/* local-address=dicom://*:*/*"

# чтобы не пугать внешнюю инфраструктуру
exit 0
