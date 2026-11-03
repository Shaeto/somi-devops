# =====================================================================
# СОМИ в контейнере — Dockerfile
# База: registry.astralinux.ru/library/astra/ubi18:latest
# (Astra Linux Special Edition 1.8, пакетная база Debian -> apt-get)
#
# Состав образа: s6-overlay (PID 1) + пакеты СОМИ (somi, somi-core,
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
# s6-overlay — менеджер процессов (PID 1)
# postgresql-client — psql/pg_isready для установки схемы на внешней БД
# apache2 — web-уровень (приходит из somi-ui, ставим явно для кеша слоёв)
# curl + gpg — скачивание и проверка ключа deb-репозитория на этапе сборки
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
    curl -fsSL https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-noarch.tar.xz -o /tmp/s6-noarch.tar.xz; \
    tar -C / -Jxpf /tmp/s6-noarch.tar.xz; \
    curl -fsSL https://github.com/just-containers/s6-overlay/releases/download/v${S6_OVERLAY_VERSION}/s6-overlay-x86_64.tar.xz -o /tmp/s6-x86_64.tar.xz; \
    tar -C / -Jxpf /tmp/s6-x86_64.tar.xz; \
    rm -f /tmp/s6-noarch.tar.xz /tmp/s6-x86_64.tar.xz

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
# 4) Здесь правим только конфиги самого apache2 (пакет уже установлен):
#   - a2dissite 000-default: пишет в /var/log/apache2 и, главное, стал бы
#     vhost-ом по умолчанию для запросов с чужим Host;
#   - a2disconf other-vhosts-access-log: CustomLog в /var/log/apache2.
# Лог-директивы vhost somi.conf (файл появляется при установке somi-ui)
# правятся ПОСЛЕ установки пакетов — см. блок «Пакеты СОМИ из репозитория».
RUN set -eux; \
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
# Исправляем скрипт postrotate в конфиге logrotate для работы внутри контейнера
RUN if [ -f /etc/logrotate.d/apache2 ]; then \
        sed -i 's|invoke-rc.d apache2 reload.*|apache2 -k graceful|g' /etc/logrotate.d/apache2; \
    fi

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

# исключаем файлы локализации СОМИ из фильтров dpkg
RUN echo "path-include /usr/share/locale/*/LC_MESSAGES/somi.mo" > /etc/dpkg/dpkg.cfg.d/docker-include-somi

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

# --- Копирование конфигурации s6-overlay -----------------------------
# Все скрипты сервисов и инициализации копируем в /etc/s6-overlay/
COPY s6-rc.d/ /etc/s6-overlay/s6-rc.d/
COPY user-bundles.d/ /etc/s6-overlay/user-bundles.d/
COPY s6-init.sh /etc/s6-overlay/scripts/s6-init.sh
RUN chmod +x /etc/s6-overlay/scripts/s6-init.sh
COPY run-somi-init.sh /usr/local/bin/run-somi-init.sh
RUN chmod +x /usr/local/bin/run-somi-init.sh

WORKDIR /var/lib/somi
ENV SOMI_ROOT=""
EXPOSE 8080 104

# В s6-overlay точка входа жестко зафиксирована.
# Нам необходимо передать управление на инициализатор s6.
ENTRYPOINT ["/init"]
