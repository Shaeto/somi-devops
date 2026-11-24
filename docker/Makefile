.PHONY: all somi push scout clean

all: somi

# собираем аргументы для docker build если они заданы
ARG_VARS := SOMI_VERSION SOMI_GIT_COMMIT SOMI_OHIF_VERSION
BUILD_ARGS := $(foreach v,$(ARG_VARS),$(if $($(v)),--build-arg $(v)=$($(v))))

IMAGE_NAME := $(or $(IMAGE_NAME),somi)
IMAGE_VERSION=$(if $(SOMI_GIT_COMMIT),$(SOMI_VERSION)-sha-$(SOMI_GIT_COMMIT),$(SOMI_VERSION))

REGISTRY := $(or $(REGISTRY),registry.yandexcloud.net)
REGISTRY_PATH := $(or $(REGISTRY_PATH),cn1h0hnldug1ekgf4qtc)

somi:
	echo "Старт сборки контейнера СОМИ $(IMAGE_NAME):$(IMAGE_VERSION)"
	docker build $(BUILD_ARGS) \
	    --pull \
	    -t $(IMAGE_NAME):$(IMAGE_VERSION) \
	    -t $(IMAGE_NAME):latest .
	docker image prune -f

push:
	echo "Старт выгрузки контейнера СОМИ $(IMAGE_NAME):latest в $(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker tag $(IMAGE_NAME):latest "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker tag $(IMAGE_NAME):latest "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):latest"
	docker push "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker push "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):latest"

scout:
	docker run --rm \
	    -v /var/run/docker.sock:/var/run/docker.sock \
	    docker/scout-cli quickview $(IMAGE_NAME):latest

clean:
	docker image prune -f
	docker builder prune -f --filter "until=24h"
