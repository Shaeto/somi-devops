.PHONY: all somi push scout clean

all: somi

# собираем аргументы для docker build если они заданы
ARG_VARS := BASE_IMAGE TARGET_OS SOMI_VERSION SOMI_GIT_COMMIT SOMI_OHIF_VERSION
BUILD_ARGS := $(foreach v,$(ARG_VARS),$(if $($(v)),--build-arg $(v)=$($(v))))

IMAGE_NAME := $(or $(IMAGE_NAME),somi)

REGISTRY_URL := $(or $(REGISTRY_URL),registry.yandexcloud.net/cn1h0hnldug1ekgf4qtc)

somi:
	echo "Старт сборки контейнера СОМИ $(IMAGE_NAME):ci"
	docker build $(BUILD_ARGS) \
	    --pull -t $(IMAGE_NAME):ci .
	docker inspect --format='{{index .Config.Labels "org.opencontainers.image.version"}}' $(IMAGE_NAME):ci
	docker image prune -f

get-labels:
	$(eval TARGET_OS := $(shell docker inspect --format='{{index .Config.Labels "org.opencontainers.image.base.os"}}' $(IMAGE_NAME):ci))
	$(eval SOMI_VERSION := $(shell docker inspect --format='{{index .Config.Labels "org.opencontainers.image.version"}}' $(IMAGE_NAME):ci))
	$(eval SOMI_GIT_COMMIT := $(shell docker inspect --format='{{index .Config.Labels "org.opencontainers.image.revision"}}' $(IMAGE_NAME):ci))
	$(eval IMAGE_VERSION := $(if $(SOMI_GIT_COMMIT),$(SOMI_VERSION)-sha-$(SOMI_GIT_COMMIT),$(SOMI_VERSION)))

push: get-labels
	echo "Старт выгрузки контейнера СОМИ $(IMAGE_NAME):ci в $(REGISTRY_URL)/$(IMAGE_NAME):$(IMAGE_VERSION)-$(TARGET_OS)"
	docker tag $(IMAGE_NAME):ci "$(REGISTRY_URL)/$(IMAGE_NAME):$(IMAGE_VERSION)-$(TARGET_OS)"
	docker tag $(IMAGE_NAME):ci "$(REGISTRY_URL)/$(IMAGE_NAME):latest-$(TARGET_OS)"
	docker push "$(REGISTRY_URL)/$(IMAGE_NAME):$(IMAGE_VERSION)-$(TARGET_OS)"
	docker push "$(REGISTRY_URL)/$(IMAGE_NAME):latest-$(TARGET_OS)"

scout:
	docker run --rm \
	    -v /var/run/docker.sock:/var/run/docker.sock \
	    docker/scout-cli quickview $(IMAGE_NAME):ci

clean:
	docker image prune -f
	docker builder prune -f --filter "until=24h"
