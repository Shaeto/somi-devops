#!/usr/bin/bash
set -euo pipefail

# добавление пользователей

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"

# группа Administrators уже есть ?
if ! /usr/bin/somi-cli "/identity/group find name='Administrators'" ; then
  # нет, добавляем группу для демонстрационных администраторов
  /usr/bin/somi-cli "/identity/group add name='Administrators' enabled=yes roles=('somi.write')"
fi

# пользователь admin уже есть ?
if ! /usr/bin/somi-cli "/identity/user find name='admin'" ; then
  # нет, создаём

  # отключаем строгую политику проверки пароля
  /usr/bin/somi-cli "/auth/password/policy set value=any"

  # создаём демонстрационного администратора и выключаем у него флаг необходимости смены пароля при первом заходе
  /usr/bin/somi-cli "/identity/user add name='admin' enabled=yes fullname='Administrator' email='info@novoscript.ru' require-change-password=no password=demo"

  # добавляем его в группу Administrators
  /usr/bin/somi-cli "/identity/group/member add group-name='Administrators' user-name='admin'"
fi
