#!/usr/bin/bash
set -euo pipefail

# добавляем сценарий автоматизации - анонимизация входящий DICOM исследований
/usr/bin/somi-cli "/automation/process find comment='demo-deid'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/automation/process add comment='demo-deid' enabled=yes action=@${SCRIPT_DIR}/simple-demo-gen-name.scn trigger=urn:somi:dicom:storage:object src-address=dicom://*/* local-address=dicom://*:*/*"
