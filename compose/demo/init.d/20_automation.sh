#!/usr/bin/bash
set -euo pipefail

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# добавляем сценарий автоматизации - анонимизация входящий DICOM исследований
/usr/bin/somi-cli "/automation/process find comment='demo-deid-1'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/automation/process add comment='demo-deid-1' enabled=yes action=@${SCRIPT_DIR}/simple-demo-gen-name.scn trigger=urn:somi:dicom:storage:object src-address=dicom://*/* local-address=dicom://*:104/SOMI"

/usr/bin/somi-cli "/automation/process find comment='demo-deid-2'" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/automation/process add comment='demo-deid-2' enabled=yes action=@${SCRIPT_DIR}/simple-demo-gen-name.scn trigger=urn:somi:dicom:storage:object src-address=dicom://*/* local-address=dicoms://*:105/SOMI"
