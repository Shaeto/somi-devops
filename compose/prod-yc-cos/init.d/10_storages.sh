#!/usr/bin/bash
set -euo pipefail

if [ -f /var/lib/somi/.somi_initialized ]; then
  exit 0
fi

# конфигурируем хранилище для данных с лимитом 1Gb, если оно отсутствует
/usr/bin/somi-cli "/storage find name=default" >/dev/null 2>&1 ||
  /usr/bin/somi-cli "/storage add name=default type=standard enabled=yes quota-size=1G"
