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
/usr/bin/somi-cli "/property/storagesDatabaseConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@${PGHOST}:${PGPORT}/${PGDATABASE}'"

# прописываем параметры доступа механизма KeyValue до базы данных (переменные переданы из compose)
/usr/bin/somi-cli "/property/keyValuesConnection set value='postgresql://${PGUSER}:${PGPASSWORD}@${PGHOST}:${PGPORT}/${PGDATABASE}'"

# группа Administrators уже есть ?
if ! /usr/bin/somi-cli "/identity/group find name='Administrators'" ; then
  # нет, добавляем группу для демонстрационных администраторов
  /usr/bin/somi-cli "/identity/group add name='Administrators' enabled=yes roles=('somi.write')"
fi

# пользователь admin уже есть ?
if ! /usr/bin/somi-cli "/identity/user find name='admin'" ; then
  # нет, создаём

  # отключаем строгую политику проверки пароля
  /usr/bin/somi-cli "/auth/password/policy set value=any"

  # создаём демонстрационного администратора и выключаем у него флаг необходимости смены пароля при первом заходе
  /usr/bin/somi-cli "/identity/user add name='admin' enabled=yes fullname='Administrator' email='info@novoscript.ru' require-change-password=no password=demo"

  # добавляем его в группу Administrators
  /usr/bin/somi-cli "/identity/group/member add group-name='Administrators' user-name='admin'"
fi

# конфигурируем хранилище для данных с лимитом 1Gb, если оно отсутствует
/usr/bin/somi-cli "/storage find name=default" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/storage add name=default type=standard enabled=yes quota-size=1G"

# запускаем локальное TCP DICOM устройство AE=SOMI порт 104
/usr/bin/somi-cli "/dicom/local find comment='demo-ae'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/dicom/local add enabled=yes address=dicom://*:104/SOMI storage-name=default comment='demo-ae'"

# разрешаем доступ до TCP DICOM AE=SOMI порт 104
/usr/bin/somi-cli "/dicom/acl find comment='demo-acl'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/dicom/acl add enabled=yes remote-address=dicom://*/* local-address=dicom://*:104/SOMI access-mode=readWrite comment='demo-acl'"

# добавляем сценарий автоматизации - анонимизация входящий DICOM исследований
/usr/bin/somi-cli "/automation/process find comment='demo-deid'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/automation/process add comment='demo-deid' enabled=yes action=@${SCRIPT_DIR}/simple-demo-gen-name.scn trigger=urn:somi:dicom:storage:object src-address=dicom://*/* local-address=dicom://*:*/*"

# чтобы не пугать внешнюю инфраструктуру
exit 0
