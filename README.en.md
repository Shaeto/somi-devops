# SOMI DEVOPS

[![Русский](assets/badges/lang-ru-inactive.svg)](README.md)
[![English](assets/badges/lang-en-active.svg)](README.en.md)
[![License: AGPL v3](assets/badges/license-agplv3.svg)](https://gnu.org)
[![Docker](assets/badges/docker.svg)](#quick-start-docker-demo-in-2-minutes)

Scripts, configurations, and manifests for quickly launching a demo, deploying via Docker, and installing **SOMI (System for Operating Medical Information)** on dedicated servers.

* **SOMI Core Source Code (AGPLv3):** [https://github.com/Shaeto/somi](https://github.com/Shaeto/somi)
* **Official Website:** [novoscript.ru](https://novoscript.ru)

---

## Quick Start: Docker Demo (in 2 minutes)

The demo environment automatically spins up the SOMI core, a web viewer, and a medical equipment emulator.

### 1. Install Dependencies (Ubuntu / Debian)
```sh
sudo apt update && sudo apt install -y make git docker.io docker-compose-v2
```

### 2. Clone the Repository
```sh
git clone https://github.com/Shaeto/somi-devops.git
cd somi-devops
```

### 3. Launch the Pre-built Demo Environment
```sh
TARGET_OS=trixie SOMI_REGISTRY=ghcr.io/shaeto \
    docker compose --project-directory compose/demo up -d --pull always
```

### 4. Verify Operation

* **Web Interface / DICOM Viewer:** open `https://localhost:8443` in your browser
  (username: **admin**, password: **demo**)
* **DICOM SCP:** AE **SOMI** TCP PORT **11104**
* **Stop and clean up the environment:**
  ```sh
  TARGET_OS=trixie SOMI_REGISTRY=ghcr.io/shaeto docker compose --project-directory compose/demo down -v
  ```
* **Stop while preserving data for the next launch:**
  ```sh
  TARGET_OS=trixie SOMI_REGISTRY=ghcr.io/shaeto docker compose --project-directory compose/demo down
  ```

<details>
<summary><b>For Developers: Local Image Build</b></summary>

If you want to build the container locally instead of pulling the pre-built image:
```sh
# Launch with local build
TARGET_OS=trixie SOMI_REGISTRY=ghcr.io/shaeto \
    docker compose --project-directory compose/demo --profile dev up -d --build

# Stop
TARGET_OS=trixie SOMI_REGISTRY=ghcr.io/shaeto \
    docker compose --project-directory compose/demo --profile dev down

# Standalone Docker container build via Make
TARGET_OS=trixie SOMI_REGISTRY=ghcr.io/shaeto \
    make somi-docker
```
</details>

---

## Dedicated Server Installation (Production)

> **Important:** The scripts use `sudo`. Run them as a user in the `sudoers` group or as `root`.

### Debian 13 (Trixie)

1. Package installation and service configuration [script source](https://raw.githubusercontent.com/Shaeto/somi-devops/refs/heads/master/linux/setup/somi_linux_initial_setup.sh)
```sh
curl -s "https://raw.githubusercontent.com/Shaeto/somi-devops/refs/heads/master/linux/setup/somi_linux_initial_setup.sh" | sudo bash
```

2. Initial SOMI configuration [script source](https://raw.githubusercontent.com/Shaeto/somi-devops/refs/heads/master/linux/setup/somi_linux_initial_config.sh)
```sh
curl -s "https://raw.githubusercontent.com/Shaeto/somi-devops/refs/heads/master/linux/setup/somi_linux_initial_config.sh" | sudo -u somi bash
```
