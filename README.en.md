# SOMI DEVOPS

[![Русский](assets/badges/lang-ru-inactive.svg)](README.md)
[![English](assets/badges/lang-en-active.svg)](README.en.md)
[![License: AGPL v3](assets/badges/license-agplv3.svg)](https://gnu.org)
[![Docker](assets/badges/docker.svg)](#quick-start-docker-demo-in-2-minutes)

Scripts, configurations, and manifests for quick demo launch, Docker deployment, and installation of **SOMI (Medical Information Processing System)** on dedicated servers (including **Astra Linux 1.8**).

* **SOMI Core Source Code (AGPLv3):** [github.com/Shaeto/somi](https://github.com/Shaeto/somi)
* **Official Website:** [novoscript.ru](https://novoscript.ru)

---

## Quick Start: Docker Demo (in 2 minutes)

The demo environment automatically spins up the SOMI core, web viewer, and a medical equipment emulator.

### 1. Install Dependencies (Ubuntu / Debian)
```sh
sudo apt update && sudo apt install -y make git docker.io docker-compose-v2
```

### 2. Clone the Repository
```sh
git clone https://github.com/Shaeto/somi-devops.git
cd somi-devops/compose/demo
```

### 3. Configure the Demo Environment

#### Based on Debian 13 (Trixie), ghcr.io registry
```sh
cp .env.trixie .env
```

#### Based on Astra Linux 1.8 SE, registry.yandexcloud.net registry
```sh
cp .env.alse18 .env
```

### 4. Start the Demo Environment
```sh
docker compose up -d --pull always
```

### 5. Verify Operation

* **Web Interface / DICOM Viewer:** open `https://localhost:8443` in your browser
  (username **admin**, password **demo**)
* **DICOM SCP:** AE **SOMI** TCP PORT **11104**

### 6. Stop and Clean Up the Environment

```sh
docker compose down -v
```

* **Stop while preserving data for the next launch:**
```sh
docker compose down
```

<details>
<summary><b>For Developers: Local Image Build</b></summary>

If you want to build the container locally instead of pulling a pre-built image:
```sh
# Start with local build
COMPOSE_PROFILES=dev docker compose up -d --build

# Stop
COMPOSE_PROFILES=dev docker compose down
```
</details>

---

## Dedicated Server Installation (Production)

> **Important:** The scripts use `sudo`. Run them as a user in the `sudoers` group or as `root`.

### Astra Linux 1.8 (x86_64)

1. Install packages and configure services ([script source](https://sourcecraft.dev/api/file/novoscript/somi-devops/astra/setup/somi_astra18_x64_86_initial_setup.sh?rev=master))
```sh
curl -s "https://sourcecraft.dev/api/file/novoscript/somi-devops/astra/setup/somi_astra18_x64_86_initial_setup.sh?rev=master" | sudo bash
```

2. Initial SOMI configuration ([script source](https://sourcecraft.dev/api/file/novoscript/somi-devops/linux/setup/somi_linux_initial_config.sh?rev=master))
```sh
curl -s "https://sourcecraft.dev/api/file/novoscript/somi-devops/linux/setup/somi_linux_initial_config.sh?rev=master" | sudo -u somi bash
```
