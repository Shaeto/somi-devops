# =====================================================================
# СОМИ в контейнере — Dockerfile
# База: registry.astralinux.ru/library/astra/ubi18:latest
# (Astra Linux Special Edition 1.8, пакетная база Debian -> apt-get)
#
# Состав образа: supervisord (PID 1) + пакеты СОМИ (somi, somi-core,
# somi-ui, somi-ohif-viewer) + apache2. БД PostgreSQL — внешняя (отдельный StatefulSet).
# Пакеты СОМИ ставятся из deb-репозитория registry.gitflic.ru (alse1.8).
#
# Хранилища: по умолчанию всё под /var/somi; внутреннее деление каталогов
# процессы СОМИ создают сами — мы НЕ создаём вложенную структуру вручную.
#
# Сборка:  docker build -t <registry>/<org>/somi:TAG .
# =====================================================================

FROM registry.astralinux.ru/library/astra/ubi18:latest

ARG DEBIAN_FRONTEND=noninteractive

# --- Системные зависимости -------------------------------------------
# supervisor — менеджер процессов (PID 1)
# postgresql-client — psql/pg_isready для установки схемы на внешней БД
# apache2 — web-уровень (приходит из somi-ui, ставим явно для кеша слоёв)
# curl + gpg — скачивание и проверка ключа deb-репозитория на этапе сборки
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        supervisor \
        apache2 \
        postgresql-client \
        curl \
        gnupg \
        ca-certificates \
        tzdata; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

# --- Пользователь somi с фиксированным UID ---------------------------
# Создаём ДО установки somi.deb: preinst пакета видит существующего
# пользователя и не создаёт свой (иначе UID будет произвольным, а
# манифесты K8s ждут 10001)
RUN set -eux; \
    getent group 10001 >/dev/null || groupadd -g 10001 somi; \
    getent passwd 10001 >/dev/null || useradd -r -u 10001 -g somi \
        -d /var/somi -s /sbin/nologin somi

# --- Настройка apache2 под работу в контейнере -----------------------
# 1) Порт 80 -> 8080 (>1024, работа без root)
RUN sed -i 's/^Listen 80$/Listen 8080/' /etc/apache2/ports.conf
# 2) Пользователь/группа apache: somi (UID 10001). Правим envvars,
#    так как он задаёт эти переменные при source.
RUN sed -i 's/^export APACHE_RUN_USER=.*/export APACHE_RUN_USER=somi/' /etc/apache2/envvars && \
    sed -i 's/^export APACHE_RUN_GROUP=.*/export APACHE_RUN_GROUP=somi/' /etc/apache2/envvars
# 3) Заглушаем предупреждение о ServerName
RUN echo "ServerName localhost" >> /etc/apache2/apache2.conf
# 4) Логи apache — в stdout/stderr, чтобы их собирал Kubernetes.
# Пакет apache2 создаёт /var/log/apache2 с правами 0750 root:adm (файлы
# 0640 root:adm) — apache от somi (UID 10001) открыть их не может, и при
# первом же старте он упадёт с "AH00098: unable to open logs"/"AH00106".
# Здесь правим только конфиги самого apache2 (пакет уже установлен):
#   - глобальный ErrorLog -> /dev/stderr;
#   - a2dissite 000-default: пишет в /var/log/apache2 и, главное, стал бы
#     vhost-ом по умолчанию для запросов с чужим Host;
#   - a2disconf other-vhosts-access-log: CustomLog в /var/log/apache2.
# Лог-директивы vhost somi.conf (файл появляется при установке somi-ui)
# правятся ПОСЛЕ установки пакетов — см. блок «Пакеты СОМИ из репозитория».
RUN set -eux; \
    sed -i 's#^ErrorLog .*#ErrorLog /dev/stderr#' /etc/apache2/apache2.conf; \
    a2dissite 000-default || true; \
    a2disconf other-vhosts-access-log || true; \
    # выключаем режим мандатной/доменной авторизации пользователей
    /usr/bin/sed -i "s/^[[:blank:]\#]*AstraMode.*on.*$/AstraMode off/" /etc/apache2/apache2.conf || true; \
    # выключаем аудит
    /usr/bin/sed -i "s/^[[:blank:]\#]*AstraAudit.*on.*$/AstraAudit off/" /etc/apache2/apache2.conf || true; \
    mkdir -p /var/log/apache2; \
    chown -R 10001:10001 /var/log/apache2
# Каталог pid apache (envvars: APACHE_PID_FILE=/var/run/apache2/...)
RUN mkdir -p /var/run/apache2 && chown -R 10001:10001 /var/run/apache2

# --- deb-репозиторий СОМИ --------------------------------------------
# Ключ репозитория скачивается на этапе сборки. Обязательная проверка
# отпечатка (TOFU-защита): ключ RSA "OOO NovoScript (repository key 2025)"
# <info@novoscript.ru>, отпечаток зафиксирован в ARG NOVOSCRIPT_KEY_FP.
# Если ключ в репозитории сменят — сборка упадёт, и это правильно.

# данные о версии СОМИ, будет использовано для установки пакетов и свойств контейнера
ARG SOMI_VERSION=unknown
ARG SOMI_GIT_COMMIT=unknown

# Записываем их в стандартизированные лейблы (OCI Image Spec)
LABEL org.opencontainers.image.version=$SOMI_VERSION
LABEL org.opencontainers.image.revision=$SOMI_GIT_COMMIT

# OHIF Viewer
ARG SOMI_OHIF_VERSION=unknown
ARG NOVOSCRIPT_REPO=https://registry.gitflic.ru/company/novoscript/package/-/deb
ARG NOVOSCRIPT_KEY_URL=https://registry.gitflic.ru/company/novoscript/package/-/deb/dists/alse1.8/public-key.asc
ARG NOVOSCRIPT_KEY_FP=184F7C74E2880143D2871B46D9CD25A7ECC40CC4

RUN set -eux; \
    mkdir -p /etc/apt/keyrings; \
    curl -fsSL "${NOVOSCRIPT_KEY_URL}" -o /tmp/novoscript.asc; \
    # проверяем отпечаток ключа: awk берёт поле fpr (10-е) из вывода
    # gpg --show-keys --with-colons (строка вида fpr:::::::::<FP>:)
    KEY_FP="$(gpg --show-keys --with-colons /tmp/novoscript.asc | \
        awk -F: '/^fpr:/ {print $10; exit}')"; \
    if [ "${KEY_FP}" != "${NOVOSCRIPT_KEY_FP}" ]; then \
        echo "FATAL: отпечаток ключа репозитория не совпадает с ожидаемым" >&2; \
        echo "  ожидался: ${NOVOSCRIPT_KEY_FP}" >&2; \
        echo "  получен:  ${KEY_FP}" >&2; \
        exit 1; \
    fi; \
    gpg --dearmor -o /etc/apt/keyrings/novoscript.gpg /tmp/novoscript.asc; \
    chmod 0644 /etc/apt/keyrings/novoscript.gpg; \
    rm -f /tmp/novoscript.asc; \
    echo "deb [signed-by=/etc/apt/keyrings/novoscript.gpg] ${NOVOSCRIPT_REPO} alse1.8 main" \
        > /etc/apt/sources.list.d/novoscript.list

# --- Пакеты СОМИ из репозитория --------------------------------------
# Начиная с 4.5.0-48 зависимость somi на сервер postgresql убрана из
# пакета — все пакеты ставятся из репо напрямую, без перепаковки.
# Контрольная проверка гарантирует, что серверные postgres-пакеты
# не попали в образ.
# somi-ohif-viewer: DICOM-вьювер OHIF
# Depends: somi-ui — ставится вместе с ним.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        somi=${SOMI_VERSION} \
        somi-core=${SOMI_VERSION} \
        somi-ui=${SOMI_VERSION} \
        somi-ohif-viewer=${SOMI_OHIF_VERSION}; \
    dpkg -l | grep -E '^ii  (somi|postgresql)' || true; \
    dpkg -l | grep -E '^(ii\s+(postgresql-[0-9]+|postgresql-common))' && \
        { echo "FATAL: сервер postgresql попал в образ"; exit 1; } || true; \
    # TLS терминируется на ingress: vhost somi.conf c блоком 443 обёрнут
    # в IfModule mod_ssl.c, без модуля он игнорируется, и apache не
    # пытается слушать 443 от имени непривилегированного пользователя.
    a2dismod ssl -f || true; \
    # выключаем принудительный проброс на https
    echo "Define SOMI_DISABLE_HTTPS_REDIRECT true" > /etc/apache2/conf.d/somi.d/general-demobox.conf || true; \
    echo "Define SOMI_PRODUCTION true" >> /etc/apache2/conf.d/somi.d/general-demobox.conf || true; \
    a2ensite somi || true; \
    # Лог-директивы vhost somi.conf перекрывают глобальный ErrorLog и
    # указывают на /var/log/apache2 (root:adm 0750) — apache от somi не
    # сможет их открыть. Перенаправляем в stdout/stderr. Файл somi.conf
    # появился только что (somi-ui), поэтому sed именно здесь, а не выше.
    sed -i -e 's#${APACHE_LOG_DIR}/somi_error.log#/dev/stderr#g' \
           -e 's#${APACHE_LOG_DIR}/somi_access.log#/dev/stdout#g' \
           -e 's#${APACHE_LOG_DIR}/somi_ssl_error.log#/dev/stderr#g' \
           -e 's#${APACHE_LOG_DIR}/somi_ssl_access.log#/dev/stdout#g' \
           -e 's#${APACHE_LOG_DIR}/somi_ssl_request.log#/dev/stdout#g' \
           /etc/apache2/sites-available/somi.conf; \
    # меняем порт на котором работают админка СОМИ и прокси API 80->8080
    sed -i 's#<VirtualHost \*:80>#<VirtualHost *:8080>#g' /etc/apache2/sites-available/somi.conf

# --- Сидирование /var/lib/somi ---------------------------------------
# В /var/lib/somi лежат conffiles из пакетов (database.xml, logger.cfg,
# logfactory.yml, pki и т.д.). В K8s на этот путь монтируется PVC, и без
# сидирования эти файлы будут скрыты пустым томом при первом запуске.
# Копируем заводские конфиги в staging: entrypoint при пустом PVC
# восстановит их оттуда.
RUN cp -a /var/lib/somi /opt/somi-var-lib-defaults && \
    chown -R 10001:10001 /opt/somi-var-lib-defaults

# --- Каталоги: только базовые, без внутренней структуры --------------
# /var/somi — хранилища по умолчанию, внутренние каталоги создают
# процессы СОМИ сами. /var/run/somi и /var/log/somi — runtime-пути.
RUN set -eux; \
    mkdir -p /var/somi /var/run/somi /var/log/somi /var/run/somi/session/php; \
    chown -R 10001:10001 /var/somi /var/run/somi /var/log/somi

# --- Конфигурация supervisord и входная точка ------------------------
COPY supervisord.conf /etc/supervisor/supervisord.conf
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

USER 10001:10001
WORKDIR /var/lib/somi

ENV SOMI_ROOT="" \
    SUPERVISOR_CONFIG=/etc/supervisor/supervisord.conf

# 8080 — apache2 (web-интерфейс, DICOMweb): Service somi-app маппит
#   80 -> 8080, TLS терминируется на ingress (ГОСТ-TLS до apache не нужен).
# 104 — DICOM (C-STORE), Service somi-dicom: NodePort 30104 -> 104.
EXPOSE 8080 104

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["supervisord", "-n", "-c", "/etc/supervisor/supervisord.conf"]
