#!/usr/bin/bash
set -euo pipefail

# записываем флаг окончания первичной инициализации
touch /var/lib/somi/.somi_initialized
chown somi:somi /var/lib/somi/.somi_initialized
