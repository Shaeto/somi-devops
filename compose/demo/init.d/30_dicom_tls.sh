#!/usr/bin/bash
set -euo pipefail

if /usr/bin/somi-cli "/dicom/local find comment='demo-ae-tls'" >/dev/null 2>&1 ; then
  exit 0
fi

# если есть сертификаты для demo-crt-a и demo-crt-b добавляем DICOM TLS сервис
if demo_crt_a=$(/usr/bin/somi-cli "/pki/certificate print fields=('fingerprint') [ find comment=demo-crt-a ]") && demo_crt_b=$(/usr/bin/somi-cli "/pki/certificate print fields=('fingerprint') [ find comment=demo-crt-b ]") ; then

  # запускаем локальное DICOM TLS устройство AE=SOMI порт 11105
  /usr/bin/somi-cli "\
    /dicom/local add \
      enabled=yes \
      storage-name=default \
      address=dicoms://*:11105/SOMI \
      certificate='${demo_crt_a}' \
      trusted-certs=('${demo_crt_b}') \
      comment='demo-ae-tls' \
    "

  # разрешаем доступ до TCP DICOM AE=SOMI порт 11105
  /usr/bin/somi-cli "/dicom/acl find comment='demo-acl-tls'" >/dev/null 2>&1 || \
    /usr/bin/somi-cli "/dicom/acl add enabled=yes remote-address=dicom://*/* local-address=dicom://*:11105/SOMI access-mode=readWrite comment='demo-acl-tls'"
fi
