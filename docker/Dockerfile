# =====================================================================
# СОМИ в контейнере — универсальный Dockerfile (Astra 1.8 / Debian 13)
# Сборка Astra (по умолчанию): docker build -t <registry>/somi:TAG .
# Сборка Debian 13:            docker build --build-arg TARGET_OS=debian -t <registry>/somi:TAG .
# Состав сборки: s6-overlay (PID 1) + пакеты СОМИ (somi, somi-core, somi-ui, somi-ohif-viewer)
#                + apache2 + внешний PostgreSQL
# Хранилища: /var/somi
# =====================================================================

ARG TARGET_OS=astra

# --- Стадия 1А: База Astra Linux 1.8 ---------------------------------
FROM registry.astralinux.ru/library/astra/ubi18:latest AS base-astra
ENV SOMI_DIST=alse1.8

# --- Стадия 1Б: База Debian 13 (Trixie) ------------------------------
FROM debian:trixie-slim AS base-debian
ENV SOMI_DIST=trixie
# Опционально: раскомментируйте, если нужны зеркала Яндекса для Debian
# RUN sed -i 's|deb.debian.org|mirror.yandex.ru|g' /etc/apt/sources.list.d/debian.sources

# --- Финальная стадия: общая логика сборки ---------------------------
FROM base-${TARGET_OS} AS final

# Повторно объявляем ARG, чтобы использовать внутри финальной стадии
ARG TARGET_OS
ARG DEBIAN_FRONTEND=noninteractive

# --- Системные зависимости -------------------------------------------
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        locales \
        logrotate \
        cron \
        apache2 \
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
    curl -fsSL https://github.com{S6_OVERLAY_VERSION}/s6-overlay-noarch.tar.xz -o /tmp/s6-noarch.tar.xz; \
    tar -C / -Jxpf /tmp/s6-noarch.tar.xz; \
    curl -fsSL https://github.com{S6_OVERLAY_VERSION}/s6-overlay-x86_64.tar.xz -o /tmp/s6-x86_64.tar.xz; \
    tar -C / -Jxpf /tmp/s6-x86_64.tar.xz; \
    rm -f /tmp/s6-noarch.tar.xz /tmp/s6-x86_64.tar.xz

# --- Пользователь somi с фиксированным UID ---------------------------
RUN set -eux; \
    getent group 10001 >/dev/null || groupadd -g 10001 somi; \
    getent passwd 10001 >/dev/null || useradd -r -u 10001 -g somi \
        -d /var/somi -s /sbin/nologin somi

# --- Настройка apache2 под работу в контейнере -----------------------
RUN sed -i 's/^Listen 80$/Listen 8080/' /etc/apache2/ports.conf
RUN echo "ServerName localhost" >> /etc/apache2/apache2.conf

RUN set -eux; \
    a2dissite 000-default || true; \
    a2disconf other-vhosts-access-log || true; \
    if [ "${TARGET_OS}" = "astra" ]; then \
        /usr/bin/sed -i "s/^[[:blank:]\#]*AstraMode.*on.*$/AstraMode off/" /etc/apache2/apache2.conf || true; \
        /usr/bin/sed -i "s/^[[:blank:]\#]*AstraAudit.*on.*$/AstraAudit off/" /etc/apache2/apache2.conf || true; \
    fi; \
    mkdir -p /var/log/apache2; \
    chown -R 10001:10001 /var/log/apache2

RUN mkdir -p /var/run/apache2 && chown -R 10001:10001 /var/run/apache2

RUN if [ -f /etc/logrotate.d/apache2 ]; then \
        sed -i 's|invoke-rc.d apache2 reload.*|apache2 -k graceful|g' /etc/logrotate.d/apache2; \
    fi

# --- deb-репозиторий СОМИ --------------------------------------------
ARG SOMI_VERSION=4.5.0-61
ARG SOMI_GIT_COMMIT=6d20ec77f63e4b5acafafe8c2f99b6b4b7df3fdf

LABEL org.opencontainers.image.version=$SOMI_VERSION
LABEL org.opencontainers.image.revision=$SOMI_GIT_COMMIT
LABEL org.opencontainers.image.base.os=$TARGET_OS

ARG SOMI_OHIF_VERSION=3.13.16-1
ARG SOMI_REPO="https://yandexcloud.net"
ARG SOMI_KEY_URL="https://sourcecraft.dev"
ARG SOMI_KEY_FP=B8283592AF92690775F857474783A6B2C221038C

# Позволяем переопределить имя дистрибутива в репозитории при сборке (по умолчанию берется из ENV стадии)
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
    DIST="${SOMI_REPO_DIST:-${SOMI_DIST}}"; \
    echo "deb [signed-by=/etc/apt/keyrings/somi.gpg] ${SOMI_REPO} ${DIST} main" \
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
        { echo "FATAL: сервер postgresql попал в образ"; exit 1; } || true; \
    a2dismod ssl -f || true; \
    echo "Define SOMI_DISABLE_HTTPS_REDIRECT true" > /etc/apache2/conf.d/somi.d/general-demobox.conf || true; \
    echo "Define SOMI_PRODUCTION true" >> /etc/apache2/conf.d/somi.d/general-demobox.conf || true; \
    a2ensite somi || true; \
    sed -i 's#<VirtualHost \*:80>#<VirtualHost *:8080>#g' /etc/apache2/sites-available/somi.conf

# --- Сидирование /var/lib/somi ---------------------------------------
RUN cp -a /var/lib/somi /opt/somi-var-lib-defaults && \
    chown -R 10001:10001 /opt/somi-var-lib-defaults

# --- Каталоги --------------------------------------------------------
RUN set -eux; \
    mkdir -p /var/somi /var/run/somi /var/log/somi /var/run/somi/session/php; \
    chown -R 10001:10001 /var/somi /var/run/somi /var/log/somi

# --- Копирование конфигурации s6-overlay -----------------------------
COPY s6-rc.d/ /etc/s6-overlay/s6-rc.d/
COPY user-bundles.d/ /etc/s6-overlay/user-bundles.d/
COPY s6-init.sh /etc/s6-overlay/scripts/s6-init.sh
RUN chmod +x /etc/s6-overlay/scripts/s6-init.sh
COPY run-somi-init.sh /usr/local/bin/run-somi-init.sh
RUN chmod +x /usr/local/bin/run-somi-init.sh

WORKDIR /var/lib/somi
ENV SOMI_ROOT=""
EXPOSE 8080 104

ENTRYPOINT ["/init"]
