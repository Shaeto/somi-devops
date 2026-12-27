#!/usr/bin/env bash
set -euo pipefail

# проверяем наличие корневого сертификата демонстрационной среды
if /usr/bin/somi-cli "/pki/certificate find comment=demo-ca" > /dev/null ; then
  printf 'демонстрационные сертификаты и ключи уже есть'
  exit 0
fi

# генерируем корневой сертификат и от него два рабочих

SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
. "$SCRIPT_DIR/demo_certs.lib"

_tmp_dir="$(mktemp -d)"
_out_dir="${_tmp_dir}/demo_certs"
_days_ca="3650"

_node_name_a="somi-router-a"
_node_dns_a="${_node_name_a}.local"
_node_ip_a="127.0.0.1"
_days_node_a="365"

_node_name_b="somi-router-b"
_node_dns_b="${_node_name_b}.local"
_node_ip_b="127.0.0.1"
_days_node_b="365"

if [ ! -f "${_out_dir}/ca.crt" ] || [ ! -f "${_out_dir}/ca.key" ]; then
    demo_gen_root_ca "${_out_dir}" "${_days_ca}"
fi

demo_gen_node_cert "${_out_dir}" "${_node_name_a}" "${_node_dns_a}" "${_node_ip_a}" "${_days_node_a}"
demo_gen_node_cert "${_out_dir}" "${_node_name_b}" "${_node_dns_b}" "${_node_ip_b}" "${_days_node_b}"

somi-cli "/pki/certificate add uri=@\"${_out_dir}/ca.crt\" comment=demo-ca"
somi-cli "/pki/certificate add uri=@\"${_out_dir}/somi-router-a.crt\" privkeyuri=@\"${_out_dir}/somi-router-a.key\" comment=demo-crt-a"
somi-cli "/pki/certificate add uri=@\"${_out_dir}/somi-router-b.crt\" privkeyuri=@\"${_out_dir}/somi-router-b.key\" comment=demo-crt-b"

# удаляем временный каталог с ключами и сертификатами
rm -rf "${_out_dir}"
