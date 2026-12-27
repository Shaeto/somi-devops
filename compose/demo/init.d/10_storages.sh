#!/usr/bin/bash
set -euo pipefail

# конфигурируем хранилище для данных с лимитом 1Gb, если оно отсутствует
/usr/bin/somi-cli "/storage find name=default" >/dev/null 2>&1 || \
  /usr/bin/somi-cli "/storage add name=default type=standard enabled=yes quota-size=1G"
