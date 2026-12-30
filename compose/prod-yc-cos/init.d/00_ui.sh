#!/usr/bin/bash
set -euo pipefail

if [ -f /var/lib/somi/.somi_initialized ]; then
  exit 0
fi

if [[ -d /etc/somi && ! -f /etc/somi/session.secret ]]; then
  openssl rand -hex 32 >/etc/somi/session.secret
  chown somi:somi /etc/somi/session.secret
  chmod 0640 /etc/somi/session.secret
fi
