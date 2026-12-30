#!/usr/bin/bash
set -euo pipefail

if [ -f /var/lib/somi/.somi_initialized ]; then
  exit 0
fi

# добавление пользователей

# группа Administrators уже есть ?
if ! /usr/bin/somi-cli "/identity/group find name='Administrators'"; then
  # нет, добавляем группу для администраторов
  /usr/bin/somi-cli "/identity/group add name='Administrators' enabled=yes roles=('somi.write')"
fi

# пользователь admin уже есть ?
if ! /usr/bin/somi-cli "/identity/user find name='admin'"; then
  # нет, создаём

  # берём предоставленный или генерируем пароль для пользователя
  GEN_PASS="$(head -c 256 /dev/urandom | tr -dc '[:alnum:]' | cut -c1-22)$(head -c 256 /dev/urandom | tr -dc '[:lower:]' | cut -c1)$(head -c 256 /dev/urandom | tr -dc '[:digit:]' | cut -c1)"
  SOMI_ADMIN_PASSWORD="${SOMI_ADMIN_PASSWORD:-$GEN_PASS}"

  # создаём администратора и включаем у него флаг необходимости смены пароля при первом заходе
  /usr/bin/somi-cli "/identity/user add name='admin' enabled=yes fullname='Administrator' require-change-password=yes password=R\"psw(${SOMI_ADMIN_PASSWORD})psw\""
  # добавляем его в группу Administrators
  /usr/bin/somi-cli "/identity/group/member add group-name='Administrators' user-name='admin'"

  # сохраняем пароль во временном файле
  (
    umask 077
    printf '%s\n' "${SOMI_ADMIN_PASSWORD}" >/var/lib/somi/initial_admin_password.txt
    chown somi:somi /var/lib/somi/initial_admin_password.txt
  )

  echo "added new SOMI user 'admin'"
  echo "initial password saved to /var/lib/somi/initial_admin_password.txt"
fi
