#!/usr/bin/bash
set -euo pipefail

# запускаем локальное TCP DICOM устройство AE=SOMI порт 11104
/usr/bin/somi-cli "/dicom/local find comment='demo-ae'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/dicom/local add enabled=yes address=dicom://*:11104/SOMI storage-name=default comment='demo-ae'"

# разрешаем доступ до TCP DICOM AE=SOMI порт 11104
/usr/bin/somi-cli "/dicom/acl find comment='demo-acl'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/dicom/acl add enabled=yes remote-address=dicom://*/* local-address=dicom://*:11104/SOMI access-mode=readWrite comment='demo-acl'"
