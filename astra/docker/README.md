# СОМИ — сборка docker-образа (по составу пакетов 4.5.0-47)

## Файлы
- `Dockerfile` — образ на базе `registry.astralinux.ru/library/astra/ubi18:latest` (Astra Linux SE 1.8, apt); пакеты СОМИ ставятся из репозитория registry.gitflic.ru (alse1.8), версия закреплена через `ARG SOMI_VERSION` (по умолчанию 4.5.0-48); OHIF Viewer — `ARG SOMI_OHIF_VERSION` (3.13.12-1).
- `supervisord.conf` — supervisord (PID 1): все сервисы СОМИ + apache2.
- `docker-entrypoint.sh` — сидирование конфигов, установка схемы БД.
- Ключ репозитория качается в Dockerfile по URL `.../dists/alse1.8/public-key.asc` и проверяется по отпечатку `ARG NOVOSCRIPT_KEY_FP` (OOO NovoScript, repository key 2025).

Начиная с somi 4.5.0-48 зависимость пакета на сервер postgresql убрана
в репозитории — перепаковка fix_somi_deb.sh больше не нужна. Ключ
репозитория скачивается на этапе сборки и проверяется по отпечатку.
## Хранилища
По умолчанию всё под `/var/somi`. Внутреннее деление каталогов
(storages, events, stat и т.д.) процессы СОМИ создают сами — Dockerfile
и entrypoint НЕ создают вложенную структуру вручную, PVC монтируется
на `/var/somi` целиком.

| Путь | Что там | Тип хранилища |
|---|---|---|
| `/usr/sbin/` | somid, somiipcd, somiworkd, somiauditd, somiadmind, somistatd, dcmsuexec | из образа |
| `/usr/bin/` | somi-cli, somipc, somiprop, somi_cleanup, somi_gen_stats и др. | из образа |
| `/usr/share/somi/` | схема БД (`database/pgsql/`), `openapi/`, `schemas/`, `web/` (только somi-ui) | из образа |
| `/usr/share/perl5/SOMI/` | perl-библиотеки СОМИ (из somi-core) | из образа |
| `/var/somi/` | хранилища СОМИ + внутренняя структура, которую создают процессы | PVC somi-data |
| `/var/lib/somi/` | conf, pki, access, tables, scripts, stash, documents, deid | PVC somi-conf |
| `/run/somi/` | pid-файлы, ipcman, webapi.sock, wampws.sock, session/php | emptyDir |
| `/var/log/somi/` | файлы логов (пишет logger.cfg) | emptyDir (или PVC) |

## Сидирование /var/lib/somi
Conffiles пакетов (database.xml, logger.cfg, logfactory.yml, pki/openssl.conf,
DH-параметры, runwizard) кладутся при установке в `/var/lib/somi`.
Если на этот путь смонтировать пустой PVC, эти файлы станут недоступны.
Поэтому Dockerfile копирует заводское содержимое в
`/opt/somi-var-lib-defaults`, а entrypoint при первом старте на пустом
PVC восстанавливает конфиги оттуда (только если database.xml ещё нет).

## Схема портов web-уровня
TLS терминируется на ingress — ГОСТ-TLS до apache не нужен:
- Браузер -> HTTPS 443 (Ingress, сертификат cert-manager)
- Ingress -> Service somi-app:80 -> apache в контейнере :8080
- apache -> unix-сокеты somid (webapi.sock, wampws.sock) — наружу не выставляются
- mod_ssl в контейнере выключен (a2dismod ssl): vhost somi.conf с блоком 443
  обёрнут в IfModule mod_ssl.c и игнорируется
- DICOM: Service somi-dicom (NodePort 30104 -> 104)

## Порядок запуска сервисов (из systemd-юнитов)
1. `somiipcd` (IPC manager) — приоритет 10
2. `somid` (router) — приоритет 20 (подключается к somiipcd)
3. `somiworkd`, `somiauditd`, `somistatd`, `somiadmind` — приоритет 30
4. `apache2` — приоритет 40 (проксирует /api /auth /wamp на unix-сокеты somid)

## Сборка и запуск
```sh
docker build -t registry.astralinux.ru/<org>/somi:TAG .

# ключ репозитория скачивается автоматически с проверкой отпечатка
# (NOVOSCRIPT_KEY_FP); если ключ сменили — сборка упадёт на этапе проверки

# закрепить другую версию:
docker build --build-arg SOMI_VERSION=4.5.0-48 --build-arg SOMI_OHIF_VERSION=3.13.12-1 -t ... .

# локальная проверка
docker run -d --name somi-test \
  -p 8080:8080 -p 104:104 \
  -v $PWD/data:/var/somi \
  -v $PWD/conf:/var/lib/somi \
  -e PG_HOST=<host> -e PG_PORT=5432 \
  -e PG_USER=somi -e PG_PASSWORD=<pass> -e PG_DB=somi \
  -e SOMI_INSTALL_SCHEMA=1 \
  registry.astralinux.ru/<org>/somi:TAG

docker logs -f somi-test
docker exec -it somi-test supervisorctl status
```

## Проверки перед сборкой в прод
1. Порты: apache на 8080; основной сервис СОМИ слушает внутренний порт — в vhost apache пропишите proxy_pass на него.
2. Логи apache: глобальный ErrorLog (apache2.conf) и ErrorLog/TransferLog в vhost somi.conf
   перенаправлены в /dev/stderr и /dev/stdout (sed по somi.conf в Dockerfile); 000-default и
   other-vhosts-access-log отключены; /var/log/apache2 отдан пользователю somi как страховка.
   Если при обновлении СОМИ vhost изменится — проверьте sed-паттерны в Dockerfile.
3. `stopwaitsecs=60` для somid — проверьте время закрытия DICOM-соединений.
4. UID 10001 (Dockerfile) совпадает с `runAsUser` в манифестах Kubernetes.
5. Схема БД: в манифестах установите переменную `SOMI_INSTALL_SCHEMA=1` или запускайте schema.install отдельным Job'ом.