# СОМИ DEVOPS

Скрипты, конфигурации и прочее нужное для установки, настройки СОМИ на выделенных серверах а также
конфигурации для автоматизации развертывания контейнеризированной версии СОМИ

## Сборка Docker контейнера

```sh
apt install -y make git docker.io
git clone https://git@git.sourcecraft.dev/novoscript/somi-devops.git
cd somi-devops
make somi-docker
```

## Установка на выделенном сервере

**Обратите:** в скриптах и в командах может использоваться sudo, 
 поэтому пользователь под которым запускаются средства автоматизации установки должен 
 входить в группу sudoers. Для полностью неинтерактивной установки лучше запускать 
 из под root.

### Astra Linux 1.8

Установка пакетов, конфигурирование сервисов [текст скрипта](https://sourcecraft.dev/api/file/novoscript/somi-devops/astra/setup/somi_astra18_x64_86_initial_setup.sh?rev=master)
```sh
curl -s "https://sourcecraft.dev/api/file/novoscript/somi-devops/astra/setup/somi_astra18_x64_86_initial_setup.sh?rev=master" | sudo bash
```

Первичная настройка СОМИ [текст скрипта](https://sourcecraft.dev/api/file/novoscript/somi-devops/linux/setup/somi_linux_initial_config.sh?rev=master)
```sh
curl -s "https://sourcecraft.dev/api/file/novoscript/somi-devops/linux/setup/somi_linux_initial_config.sh?rev=master" | sudo -u somi bash
```

## Развертывание на Kubernetes

