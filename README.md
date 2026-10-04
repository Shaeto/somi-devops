# СОМИ DEVOPS

Скрипты, конфигурации и прочее нужное для установки, настройки СОМИ на выделенных серверах а также
конфигурации для автоматизации развертывания контейнеризированной версии СОМИ

## Сборка контейнера

### Astra Linux 1.8

```sh
apt install -y make git docker.io
git clone https://gitflic.ru/project/novoscript/somi-devops.git
cd somi-devops
make docker-somi-alse18
```

## Установка на выделенном сервере

**Обратите:** в скриптах и в командах может использоваться sudo, 
 поэтому пользователь под которым запускаются средства автоматизации установки должен 
 входить в группу sudoers. Для полностью неинтерактивной установки лучше запускать 
 из под root.

### Astra Linux 1.8

```sh
curl -s https://gitflic.ru/project/novoscript/somi-devops/blob/raw?file=astra%2Fsetup%2Fnovoscript_astra18_x64_86_somi_initial_setup.sh | sudo bash
```

[текст скрипта](https://gitflic.ru/project/novoscript/somi-devops/blob/raw?file=astra%2Fsetup%2Fnovoscript_astra18_x64_86_somi_initial_setup.sh)

## Развертывание на Kubernetes

