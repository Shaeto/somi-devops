# =====================================================================
# СОМИ в контейнере — универсальный Dockerfile (Astra 1.8 / Debian 13)
# Сборка Astra 1.8 (по умолчанию):
#   docker build -t <registry>/somi:TAG .
# Сборка Debian 13 (Trixie):
#   docker build --build-arg BASE_IMAGE=debian:trixie-slim --build-arg TARGET_OS=trixie -t <registry>/somi:TAG .
# Состав сборки: s6-overlay (PID 1) + пакеты СОМИ (somi, somi-core, somi-ui, somi-ohif-viewer)
#                + apache2 + внешний PostgreSQL
# Хранилища: /var/somi
# =====================================================================

ARG BASE_IMAGE=registry.astralinux.ru/library/astra/ubi18:latest
FROM ${BASE_IMAGE}

ARG BASE_IMAGE
ARG TARGET_OS=alse1.8
ARG DEBIAN_FRONTEND=noninteractive

# --- Системные зависимости -------------------------------------------
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        locales \
        logrotate \
        cron \
        apache2 \
        openssl \
        postgresql-client \
        curl \
        gnupg \
        ca-certificates \
        tzdata \
        xz-utils; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/*

# Настраиваем и генерируем русскую локаль
RUN sed -i -e 's/# ru_RU.UTF-8 UTF-8/ru_RU.UTF-8 UTF-8/' /etc/locale.gen \
    && locale-gen

# --- Установка s6-overlay v3 -----------------------------------------
ARG S6_OVERLAY_VERSION=3.2.3.2
RUN set -eux; \
    curl -fsSL https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-noarch.tar.xz -o /tmp/s6-noarch.tar.xz; \
    tar -C / -Jxpf /tmp/s6-noarch.tar.xz; \
    curl -fsSL https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-x86_64.tar.xz -o /tmp/s6-x86_64.tar.xz; \
    tar -C / -Jxpf /tmp/s6-x86_64.tar.xz; \
    rm -f /tmp/s6-noarch.tar.xz /tmp/s6-x86_64.tar.xz

# --- Пользователь somi с фиксированным UID ---------------------------
RUN set -eux; \
    getent group 10001 >/dev/null || groupadd -g 10001 somi; \
    getent passwd 10001 >/dev/null || useradd -r -u 10001 -g somi \
        -d /var/somi -s /sbin/nologin somi


# --- deb-репозиторий СОМИ --------------------------------------------
ARG SOMI_VERSION=4.5.0-74
ARG SOMI_GIT_COMMIT=1ebc879f6aed2c8cd67b8254b2efb0e66db58fe0

LABEL org.opencontainers.image.version=$SOMI_VERSION
LABEL org.opencontainers.image.revision=$SOMI_GIT_COMMIT
LABEL org.opencontainers.image.base.name="${BASE_IMAGE}"
LABEL org.opencontainers.image.base.os=$TARGET_OS

ARG SOMI_OHIF_VERSION=3.14.0-1
ARG SOMI_REPO=""
ARG SOMI_REPO_ALSE18="https://registry.yandexcloud.net/debian/cn1opanr3c57rsgectr8"
ARG SOMI_REPO_TRIXIE="https://registry.yandexcloud.net/debian/cn1msvccdkf8i0r99q2r"
ARG SOMI_KEY_URL="https://sourcecraft.dev/api/file/novoscript/novoscript/keys/novoscript_deb_2026_yandex_cloud_registry_pub.asc?rev=master"
ARG SOMI_KEY_FP=B8283592AF92690775F857474783A6B2C221038C

# Опциональное переопределение ветки репозитория (по умолчанию используется значение TARGET_OS)
ARG SOMI_REPO_DIST=""

RUN set -eux; \
    mkdir -p /etc/apt/keyrings; \
    curl -fsSL "${SOMI_KEY_URL}" -o /tmp/somi.asc; \
    KEY_FP="$(gpg --show-keys --with-colons /tmp/somi.asc | \
        awk -F: '/^fpr:/ {print $10; exit}')"; \
    if [ "${KEY_FP}" != "${SOMI_KEY_FP}" ]; then \
        echo "FATAL: отпечаток ключа репозитория не совпадает с ожидаемым" >&2; \
        echo "  ожидался: ${SOMI_KEY_FP}" >&2; \
        echo "  получен:  ${KEY_FP}" >&2; \
        exit 1; \
    fi; \
    gpg --dearmor -o /etc/apt/keyrings/somi.gpg /tmp/somi.asc; \
    chmod 0644 /etc/apt/keyrings/somi.gpg; \
    rm -f /tmp/somi.asc; \
    \
    if [ -n "${SOMI_REPO}" ]; then \
        REPO_URL="${SOMI_REPO}"; \
    else \
        case "${TARGET_OS}" in \
            alse1.8) REPO_URL="${SOMI_REPO_ALSE18}" ;; \
            trixie)  REPO_URL="${SOMI_REPO_TRIXIE}" ;; \
            *)       echo "FATAL: неизвестная TARGET_OS=${TARGET_OS}, задайте SOMI_REPO явно" >&2; exit 1 ;; \
        esac; \
    fi; \
    \
    DIST="${SOMI_REPO_DIST:-${TARGET_OS}}"; \
    echo "deb [signed-by=/etc/apt/keyrings/somi.gpg] ${REPO_URL} ${DIST} main" \
        > /etc/apt/sources.list.d/somi.list

RUN echo "path-include /usr/share/locale/*/LC_MESSAGES/somi.mo" > /etc/dpkg/dpkg.cfg.d/docker-include-somi

# --- Пакеты СОМИ из репозитория --------------------------------------
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        somi=${SOMI_VERSION} \
        somi-core=${SOMI_VERSION} \
        somi-ui=${SOMI_VERSION} \
        somi-ohif-viewer=${SOMI_OHIF_VERSION}; \
    dpkg -l | grep -E '^ii  (somi|postgresql)' || true; \
    dpkg -l | grep -E '^(ii\s+(postgresql-[0-9]+|postgresql-common))' && \
        { echo "FATAL: сервер postgresql попал в образ"; exit 1; } || true;

# --- Сидирование /var/lib/somi ---------------------------------------
RUN cp -a /var/lib/somi /opt/somi-var-lib-defaults && \
    chown -R 10001:10001 /opt/somi-var-lib-defaults

# --- Каталоги --------------------------------------------------------
RUN set -eux; \
    mkdir -p /var/somi /var/run/somi /var/log/somi /var/run/somi/session/php; \
    chown -R 10001:10001 /var/somi /var/run/somi /var/log/somi

# --- Настройка apache2 под работу в контейнере (после установки пакетов СОМИ) ---
RUN set -eux; \
    a2enmod ssl headers rewrite; \
    a2dissite 000-default || true; \
    a2disconf other-vhosts-access-log || true; \
    \
    # Дефолтный порт 443, если не переопределен при запуске контейнера
    echo 'export HTTPS_PORT=${HTTPS_PORT:-443}' >> /etc/apache2/envvars; \
    \
    # Отключаем 80 порт и переводим 443 на переменную ${HTTPS_PORT}
    sed -i 's/^Listen 80$/#Listen 80/' /etc/apache2/ports.conf; \
    sed -i 's/Listen 443/Listen ${HTTPS_PORT}/g' /etc/apache2/ports.conf; \
    sed -i '/<VirtualHost \*:80>/,/<\/VirtualHost>/d' /etc/apache2/sites-available/somi.conf; \
    \
    # Настраиваем somi.conf: убираем :443 из ServerName и меняем порт VirtualHost
    sed -i 's/ServerName somi.novoscript.ru:443/ServerName somi.novoscript.ru/g' /etc/apache2/sites-available/somi.conf; \
    sed -i -E 's/<VirtualHost[[:space:]]+(_default_|\*):443>/<VirtualHost *:${HTTPS_PORT}>/g' /etc/apache2/sites-available/somi.conf; \
    \
    # Подменяем дефолтные пути сертификатов в somi.conf на /var/lib/somi/ssl/
    sed -i 's|/etc/ssl/certs/localhost.crt|/var/lib/somi/ssl/somi.crt|g' /etc/apache2/sites-available/somi.conf; \
    sed -i 's|/etc/ssl/private/localhost.key|/var/lib/somi/ssl/somi.key|g' /etc/apache2/sites-available/somi.conf; \
    sed -i 's|/etc/pki/tls/certs/localhost.crt|/var/lib/somi/ssl/somi.crt|g' /etc/apache2/sites-available/somi.conf; \
    sed -i 's|/etc/pki/tls/private/localhost.key|/var/lib/somi/ssl/somi.key|g' /etc/apache2/sites-available/somi.conf; \
    sed -i 's|SSLCACertificateFile /etc/pki/tls/certs/ca-bundle.crt|# SSLCACertificateFile|g' /etc/apache2/sites-available/somi.conf; \
    \
    echo "Define SOMI_DISABLE_HTTPS_REDIRECT true" > /etc/apache2/conf.d/somi.d/general-demobox.conf; \
    echo "Define SOMI_PRODUCTION true" >> /etc/apache2/conf.d/somi.d/general-demobox.conf; \
    a2ensite somi; \
    echo "ServerName localhost" >> /etc/apache2/apache2.conf; \
    \
    if [ "${TARGET_OS}" = "alse1.8" ]; then \
        /usr/bin/sed -i "s/^[[:blank:]\#]*AstraMode.*on.*$/AstraMode off/" /etc/apache2/apache2.conf || true; \
        /usr/bin/sed -i "s/^[[:blank:]\#]*AstraAudit.*on.*$/AstraAudit off/" /etc/apache2/apache2.conf || true; \
    fi; \
    mkdir -p /var/log/apache2 /var/run/apache2; \
    chown -R 10001:10001 /var/log/apache2 /var/run/apache2

RUN if [ -f /etc/logrotate.d/apache2 ]; then \
        sed -i 's|invoke-rc.d apache2 reload.*|apache2 -k graceful|g' /etc/logrotate.d/apache2; \
    fi

# --- Копирование конфигурации s6-overlay -----------------------------
COPY s6-rc.d/ /etc/s6-overlay/s6-rc.d/
COPY user-bundles.d/ /etc/s6-overlay/user-bundles.d/
COPY s6-init.sh /etc/s6-overlay/scripts/s6-init.sh
RUN chmod +x /etc/s6-overlay/scripts/s6-init.sh
COPY run-somi-init.sh /usr/local/bin/run-somi-init.sh
RUN chmod +x /usr/local/bin/run-somi-init.sh

WORKDIR /var/lib/somi
ENV SOMI_ROOT=""
EXPOSE 8443 104 105

ENTRYPOINT ["/init"]
