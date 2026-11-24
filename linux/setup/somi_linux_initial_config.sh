#!/usr/bin/bash

# title		: somi_linux_initial_config.sh
# description	: create SOMI initial config
# args          :
# author       	: Evgeny Sabelskiy
# email         : evgeny.sabelskiy@yandex.ru 

if [ $(/usr/bin/id -un) != "somi" ] ; then
    echo "please run $0 under somi permissions"
    exit 255
fi

# change this to set initial password for admin user
SET_INITIAL_ADMIN_PASSWORD=$(tr -cd '[:alnum:]@#$%*+-_' </dev/urandom | fold -w24 | head -n1)

# get script base path
BASEDIR=$(/usr/bin/realpath $(/usr/bin/dirname $0))
if [ ! -d "$BASEDIR" ] || [ ! -w "$BASEDIR" ]; then
  # script was run from stdin ?
  BASEDIR="/tmp"
fi

# make a log file name
BUILD_LOG_FILE="$BASEDIR/somi_linux_initial_config-$(/bin/date +'%Y-%m-%d %H:%M:%S').log"

function log_message {
  local logfile="$BUILD_LOG_FILE"
  local message=$1
  local timestamp=$(/bin/date +"%Y-%m-%d %H:%M:%S")

  echo "$timestamp - $message" >> "$logfile"
  echo "$message"
}

function cmd_failed {
  # debugging message, bad compatibility
  echo "${BASH_SOURCE[1]##*/}:${FUNCNAME[1]}[${BASH_LINENO[0]}], failed with result=$?"
  exit 255
}

log_message "device info"
echo "00000001" > /var/lib/somi/serial || cmd_failed
/usr/bin/chown somi:somi /var/lib/somi/serial || cmd_failed
echo "name=demo box" > /var/lib/somi/registration || cmd_failed
/usr/bin/chown somi:somi /var/lib/somi/registration || cmd_failed

# пользователь admin уже есть ?
if ! /usr/bin/somi-cli "/identity/user find name='admin'" ; then
  # нет, добавляем
  echo /usr/bin/somi-cli "/identity/user add name='admin' enabled=yes fullname='Administrator' require-change-password=yes password=R\"psw(${SET_INITIAL_ADMIN_PASSWORD})psw\"" || cmd_failed
  /usr/bin/somi-cli "/identity/user add name='admin' enabled=yes fullname='Administrator' require-change-password=yes password=R\"psw(${SET_INITIAL_ADMIN_PASSWORD})psw\"" || cmd_failed
  echo "added new SOMI user 'admin'"
  echo "password is $SET_INITIAL_ADMIN_PASSWORD"
  echo "please change it upon your first login"
fi

# группа Administrators уже есть ?
if ! /usr/bin/somi-cli "/identity/group find name='Administrators'" ; then
  # нет, добавляем группу администраторов
  /usr/bin/somi-cli "/identity/group add name='Administrators' enabled=yes members=( 'admin' ) roles=('somi.write')" || cmd_failed
  echo "added new SOMI group 'Administrators'"
fi

log_message "end"

# version	: 0.1
# date		: 06-11-2026
# changes	: initial version
