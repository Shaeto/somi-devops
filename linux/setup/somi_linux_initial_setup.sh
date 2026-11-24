#!/usr/bin/bash

# title		: somi_linux_initial_setup.sh
# description	: install SOMI
# args          :
# author       	: Evgeny Sabelskiy
# email         : evgeny.sabelskiy@yandex.ru 

if [ $(/usr/bin/id -un) != "root" ] ; then
    echo "please run $0 under root permissions"
    exit 255
fi

PGDATABASE="somi"

# get script base path
BASEDIR=$(/usr/bin/realpath $(/usr/bin/dirname $0))
if [ ! -d "$BASEDIR" ] ; then
  # script was run from stdin ?
  BASEDIR="/tmp"
fi

# make a log file name
BUILD_LOG_FILE="$BASEDIR/somi_linux_initial_setup-$(/bin/date +'%Y-%m-%d %H:%M:%S').log"

function log_message {
  local logfile="$BUILD_LOG_FILE"
  local message=$1
  local timestamp=$(/bin/date +"%Y-%m-%d %H:%M:%S")

  /usr/bin/echo "$timestamp - $message" >> "$logfile"
  /usr/bin/echo "$message"
}

function cmd_failed {
  # debugging message, bad compatibility
  /usr/bin/echo "${BASH_SOURCE[1]##*/}:${FUNCNAME[1]}[${BASH_LINENO[0]}], failed with result=$?"
  exit 255
}

log_message "Resynchronize the package index files"
/usr/bin/apt-get update || cmd_failed

log_message "Install database"
/usr/bin/apt-get install -y postgresql || cmd_failed

log_message "begin"
log_message "output logs to $BUILD_LOG_FILE"

log_message "check user somi"

/usr/bin/id somi > /dev/null 2>&1
if [ $? -ne 0 ] ; then
  log_message "* Add new user 'somi'"
  /usr/sbin/useradd -d /var/somi -r -s "/usr/sbin/nologin" somi || cmd_failed
  # /usr/bin/passwd somi || cmd_failed
fi

mkdir -p /var/lib/somi || cmd_failed

log_message "install product"
/usr/bin/apt-get install -y somi somi-ui || cmd_failed

log_message "tune apache2 configs"
/usr/bin/systemctl stop apache2

# после перевода UI на отдельный сервер это не требуется но следует убедиться что пользователь и группа - www-data
# change default user
#/usr/bin/sed -i "s/APACHE_RUN_USER=www-data/APACHE_RUN_USER=somi/" /etc/apache2/envvars || cmd_failed
#/usr/bin/sed -i "s/APACHE_RUN_GROUP=www-data/APACHE_RUN_GROUP=somi/" /etc/apache2/envvars || cmd_failed

/usr/sbin/a2dissite 000-default || cmd_failed
/usr/sbin/a2ensite somi || cmd_failed

log_message "initialising database"
/usr/bin/systemctl stop postgresql.service || cmd_failed
# /usr/bin/postgresql-setup --initdb --unit postgresql || :
/usr/bin/systemctl enable postgresql.service || cmd_failed
/usr/bin/systemctl start postgresql.service || cmd_failed

sudo -u postgres /usr/bin/psql template1 --variable=DATABASE=${PGDATABASE} -f /usr/share/somi/database/pgsql/0.01/000_init_pgsql.sql || true
sudo -u somi /usr/share/somi/database/schema.install -d "${PGDATABASE}" >> /var/log/somi/schema.install.log 2>&1 || cmd_failed

if [ ! -s /etc/ssl/private/localhost.key ] ; then
  log_message "generate default self-signed TLS certificate"
  /usr/bin/openssl req -new -x509 -nodes -days 365 -newkey rsa:4096 -keyout /etc/ssl/private/localhost.key -out /etc/ssl/certs/localhost.crt
fi

/usr/bin/systemctl restart somiipcd.service

log_message "restarting router"
/usr/bin/systemctl start somid || cmd_failed

log_message "Enabling httpd service to start on boot"
/usr/bin/systemctl enable apache2 || cmd_failed "enable httpd service"

log_message "restarting apache"
/usr/bin/systemctl start apache2 || cmd_failed

/usr/bin/systemctl restart somiworkd.service
/usr/bin/systemctl restart somiauditd.service
/usr/bin/systemctl restart somiadmind.service
/usr/bin/systemctl restart somistatd.service
/usr/bin/systemctl restart somiui.service

log_message "end"

# version	: 0.1
# date		: 06-11-2026
# changes	: initial version
