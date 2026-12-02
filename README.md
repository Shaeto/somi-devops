# СОМИ DEVOPS

[![Русский](assets/badges/lang-ru-active.svg)](README.md)
[![English](assets/badges/lang-en-inactive.svg)](README.en.md)
[![License: AGPL v3](assets/badges/license-agplv3.svg)](https://gnu.org)
[![Docker](assets/badges/docker.svg)](#быстрый-старт-демонстрация-в-docker-за-2-минуты)

Скрипты, конфигурации и манифесты для быстрого запуска демонстрации, развертывания в Docker и установки **СОМИ (Система обработки медицинской информации)** на выделенных серверах (включая **Astra Linux 1.8**).

* **Исходный код ядра СОМИ (AGPLv3):** [sourcecraft.dev/novoscript/somi](https://sourcecraft.dev/novoscript/somi)
* **Официальный сайт:** [novoscript.ru](https://novoscript.ru)

---

## Быстрый старт: Демонстрация в Docker (за 2 минуты)

Демо-стенд автоматически поднимает ядро СОМИ, веб-вьювер и эмулятор медицинского оборудования.

### 1. Установка зависимостей (Ubuntu / Debian)
```sh
sudo apt update && sudo apt install -y make git docker.io docker-compose-v2
```

### 2. Клонирование репозитория
```sh
git clone https://git@git.sourcecraft.dev/novoscript/somi-devops.git
cd somi-devops
```

### 3. Запуск готового демо-стенда
```sh
docker compose --project-directory compose/demo up -d --pull always
```

### 4. Проверка работы

* **Веб-интерфейс / DICOM-вьювер:** откройте в браузере `https://localhost:8443`
  (пользователь **admin**, пароль **demo**)
* **DICOM SCP:** AE **SOMI** TCP PORT **11104**
* **Остановка и очистка стенда:**
  ```sh
  docker compose --project-directory compose/demo down -v
  ```
* **Остановка с сохранением данных для следующего запуска:**
  ```sh
  docker compose --project-directory compose/demo down
  ```

<details>
<summary><b>Для разработчиков: локальная сборка образа</b></summary>

Если вы хотите собрать контейнер локально вместо загрузки готового образа:
```sh
# Запуск с локальной сборкой
docker compose --project-directory compose/demo --profile dev up -d --build

# Остановка
docker compose --project-directory compose/demo --profile dev down

# Отдельная сборка Docker-контейнера через Make
make somi-docker
```
</details>

---

## Установка на выделенном сервере (Production)

> **Важно:** Скрипты используют `sudo`. Запускайте их от имени пользователя, входящего в группу `sudoers`, либо из-под `root`.

### Astra Linux 1.8 (x86_64)

1. Установка пакетов, конфигурирование сервисов [текст скрипта](https://sourcecraft.dev/api/file/novoscript/somi-devops/astra/setup/somi_astra18_x64_86_initial_setup.sh?rev=master)
```sh
curl -s "https://sourcecraft.dev/api/file/novoscript/somi-devops/astra/setup/somi_astra18_x64_86_initial_setup.sh?rev=master" | sudo bash
```

2. Первичная настройка СОМИ [текст скрипта](https://sourcecraft.dev/api/file/novoscript/somi-devops/linux/setup/somi_linux_initial_config.sh?rev=master)
```sh
curl -s "https://sourcecraft.dev/api/file/novoscript/somi-devops/linux/setup/somi_linux_initial_config.sh?rev=master" | sudo -u somi bash
```
