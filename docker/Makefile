.PHONY: all somi push scout clean

all: somi

# собираем аргументы для docker build если они заданы
ARG_VARS := SOMI_VERSION SOMI_GIT_COMMIT SOMI_OHIF_VERSION
BUILD_ARGS := $(foreach v,$(ARG_VARS),$(if $($(v)),--build-arg $(v)=$($(v))))

IMAGE_NAME := $(or $(IMAGE_NAME),somi)

REGISTRY := $(or $(REGISTRY),registry.yandexcloud.net)
REGISTRY_PATH := $(or $(REGISTRY_PATH),cn1h0hnldug1ekgf4qtc)

somi:
	echo "Старт сборки контейнера СОМИ $(IMAGE_NAME):ci"
	docker build $(BUILD_ARGS) \
	    --pull -t $(IMAGE_NAME):ci .
	docker inspect --format='{{index .Config.Labels "org.opencontainers.image.version"}}' $(IMAGE_NAME):ci
	docker image prune -f

get-labels:
	$(eval SOMI_VERSION := $(shell docker inspect --format='{{index .Config.Labels "org.opencontainers.image.version"}}' $(IMAGE_NAME):ci))
	$(eval SOMI_GIT_COMMIT := $(shell docker inspect --format='{{index .Config.Labels "org.opencontainers.image.revision"}}' $(IMAGE_NAME):ci))
	$(eval IMAGE_VERSION := $(if $(SOMI_GIT_COMMIT),$(SOMI_VERSION)-sha-$(SOMI_GIT_COMMIT),$(SOMI_VERSION)))

push: get-labels
	echo "Старт выгрузки контейнера СОМИ $(IMAGE_NAME):ci в $(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker tag $(IMAGE_NAME):ci "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker tag $(IMAGE_NAME):ci "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):latest"
	docker push "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker push "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):latest"

scout:
	docker run --rm \
	    -v /var/run/docker.sock:/var/run/docker.sock \
	    docker/scout-cli quickview $(IMAGE_NAME):ci

clean:
	docker image prune -f
	docker builder prune -f --filter "until=24h"
