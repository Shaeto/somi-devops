#!/usr/bin/bash
set -euo pipefail

if [ -f /var/lib/somi/.somi_initialized ]; then
  exit 0
fi

# запускаем локальное TCP DICOM устройство AE=SOMI порт 104
/usr/bin/somi-cli "/dicom/local find comment='initial-ae'" >/dev/null 2>&1 ||
  /usr/bin/somi-cli "/dicom/local add enabled=yes address=dicom://*:104/SOMI storage-name=default comment='initial-ae'"

# добавляем НЕ ВКЛЮЧЕННОЕ правило доступ до TCP DICOM AE=SOMI порт 104 с любого DICOM устройства
/usr/bin/somi-cli "/dicom/acl find comment='initial-acl'" >/dev/null 2>&1 ||
  /usr/bin/somi-cli "/dicom/acl add enabled=no remote-address=dicom://*/* local-address=dicom://*:104/SOMI access-mode=readWrite comment='initial-acl'"
