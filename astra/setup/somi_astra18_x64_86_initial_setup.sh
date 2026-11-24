#!/usr/bin/bash

# title		: astra1.8_somi_initial_setup.sh
# description	: setup SOMI environment for [astra linux 1.8/somi 4.5.X]
# args          :
# author       	: Evgeny Sabelskiy
# email         : evgeny.sabelskiy@yandex.ru 

if [ $(/usr/bin/id -un) != "root" ] ; then
    echo "please run $0 under root permissions"
    exit 255
fi

REGISTRY_HOST="registry.yandexcloud.net"
REGISTRY_URL="https://registry.yandexcloud.net/debian/cn1opanr3c57rsgectr8"
SOMI_REPO_KEY_URL="https://sourcecraft.dev/api/file/novoscript/novoscript/keys/novoscript_deb_2026_yandex_cloud_registry_pub.asc?rev=master"
SOMI_CODE_KEY_URL="https://sourcecraft.dev/api/file/novoscript/somi-devops/astra/keys/5321144613_pub.asc?rev=master"

# change this to set initial password for router/admin user
SET_ROUTER_ADMIN_PASSWORD="somi-admin"

# get script base path
BASEDIR=$(/usr/bin/realpath $(/usr/bin/dirname $0))
if [ ! -d "$BASEDIR" ] ; then
  # script was run from stdin ?
  BASEDIR="/tmp"
fi

# make a log file name
BUILD_LOG_FILE="$BASEDIR/astra1.8_somi_initial_setup-$(/bin/date +'%Y-%m-%d %H:%M:%S').log"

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

log_message "Install a minimum set of tools"
/usr/bin/apt-get install -y astra-update curl openssl gpg || cmd_failed

log_message "Install database"
/usr/bin/apt-get install -y postgresql || cmd_failed

log_message "begin"
log_message "output logs to $BUILD_LOG_FILE"

if [ ! -s "/etc/apt/keyrings/somi.asc" ] ; then
  log_message "import GPG key for the SOMI production repository"
  curl -L "${SOMI_REPO_KEY_URL}" -o /etc/apt/keyrings/somi.asc || cmd_failed
fi

if [ ! -s "/etc/apt/preferences.d/somi.pref" ] ; then
  echo "Rising SOMI repo priority..."
  mkdir -p /etc/apt/preferences.d
  cat << EOF | tee /etc/apt/preferences.d/somi.pref || cmd_failed
Package: *
Pin: origin ${REGISTRY_HOST}
Pin-Priority: 1000
EOF
fi

if [ ! -s "/etc/apt/sources.list.d/somi.list" ] ; then
  log_message "create APT config for SOMI production repository"
  cat <<EOF > "/etc/apt/sources.list.d/somi.list" || cmd_failed
  echo "deb [signed-by=/etc/apt/keyrings/somi.asc] ${REGISTRY_URL} alse1.8 main" | tee /etc/apt/sources.list.d/somi.list
EOF
  /usr/bin/apt-get update || cmd_failed
fi

log_message "Update after repo configuration"
/usr/sbin/astra-update -A -r -T || cmd_failed

log_message "check user somi"

/usr/bin/id somi > /dev/null 2>&1
if [ $? -ne 0 ] ; then
  log_message "* Add new user 'somi'"
  /usr/sbin/useradd -d /var/somi -r -s "/usr/sbin/nologin" somi || cmd_failed
  # /usr/bin/passwd somi || cmd_failed
fi

# явно назначаем классификационную метку пользователю
/usr/sbin/pdpl-user -l 0:0 -i 63 somi || cmd_failed

log_message "allow postgres to read somi mac label"

# как рекомендовано в РУСБ.10015-01 95 01-1, 17.3.2.2. Настройка сервера для работы в условиях мандатного управления доступом и МКЦ
/usr/sbin/pdpl-user -l 0:0 -i 63 postgres || cmd_failed
/usr/bin/setfacl -d -m u:postgres:r /etc/parsec/{macdb,capdb} || cmd_failed
/usr/bin/setfacl -R -m u:postgres:r /etc/parsec/{macdb,capdb} || cmd_failed
/usr/bin/setfacl -m u:postgres:rx /etc/parsec/{macdb,capdb} || cmd_failed

mkdir -p /var/lib/somi || cmd_failed

if [ ! -s "/etc/digsig/keys/5321144613_pub.gpg" ] ; then
  log_message "install vendor code public key"
  /usr/bin/curl -fsSL $SOMI_CODE_KEY_URL | sudo /usr/bin/gpg --dearmor -o /etc/digsig/keys/5321144613_pub.gpg || cmd_failed

  /usr/sbin/update-initramfs -u -k all || cmd_failed
fi

log_message "install product"
/usr/bin/apt-get install -y libgost-astra somi somi-ui

log_message "tune apache2 configs"
/usr/bin/systemctl stop apache2

# после перевода UI на отдельный сервер это не требуется но следует убедиться что пользователь и группа - www-data
# change default user
# /usr/bin/sed -i "s/APACHE_RUN_USER=www-data/APACHE_RUN_USER=somi/" /etc/apache2/envvars || cmd_failed
# /usr/bin/sed -i "s/APACHE_RUN_GROUP=www-data/APACHE_RUN_GROUP=somi/" /etc/apache2/envvars || cmd_failed

# enable custom authentication (TODO: use conf.d to override this option)
/usr/bin/sed -i "s/^[[:blank:]\#]*AstraMode.*on.*$/AstraMode off/" /etc/apache2/apache2.conf || cmd_failed

/usr/sbin/a2dissite 000-default || cmd_failed
/usr/sbin/a2ensite somi || cmd_failed

log_message "install timesyncd"
/usr/bin/apt-get install -y systemd-timesyncd || cmd_failed

log_message "configure timesyncd"
/usr/bin/timedatectl set-ntp true || cmd_failed
/usr/bin/systemctl enable systemd-timesyncd || cmd_failed
/usr/bin/systemctl start systemd-timesyncd || cmd_failed

log_message "initialising database"
/usr/bin/systemctl stop postgresql.service || cmd_failed
# /usr/bin/postgresql-setup --initdb --unit postgresql || :
/usr/bin/systemctl enable postgresql.service || cmd_failed
/usr/bin/systemctl start postgresql.service || cmd_failed

# в теории это не нужно, если всё ок то удалить
# su - postgres -c "/usr/bin/psql template1 -c 'CREATE USER somi WITH CREATEDB'" || :
# su - postgres -c "/usr/bin/psql template1 -c 'CREATE DATABASE somi owner somi ENCODING UTF8'" || :

sudo -u postgres /usr/bin/psql template1 --variable=DATABASE=${PGDATABASE} -f /usr/share/somi/database/pgsql/0.01/000_init_pgsql.sql || true
sudo -u somi /usr/share/somi/database/schema.install -d "${PGDATABASE}" >> /var/log/somi/schema.install.log 2>&1 || cmd_failed

log_message "init router configs"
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

# version	: 0.2
# date		: 24-11-2026
# changes	: смена расположения репозитория, адаптация под новую конфигурацию apache

# version	: 0.1
# date		: 20-09-2026
# changes	: initial version
