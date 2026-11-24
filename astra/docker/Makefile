.PHONY: all somi push scout

all: somi

SOMI_VERSION := $(or $(SOMI_VERSION),4.5.0-53)
SOMI_GIT_COMMIT := $(or $(SOMI_GIT_COMMIT),8a2d8c2867a89cfd95c60454cc3501277f18c89e)
SOMI_OHIF_VERSION := $(or $(SOMI_OHIF_VERSION),3.13.15-1)
IMAGE_NAME := $(or $(IMAGE_NAME),somi)
IMAGE_VERSION=$(if $(SOMI_GIT_COMMIT),$(SOMI_VERSION)-sha-$(SOMI_GIT_COMMIT),$(SOMI_VERSION))

REGISTRY := $(or $(REGISTRY),pkg.sourcecraft.tech)
REGISTRY_PATH := $(or $(REGISTRY_PATH),cr/novoscript/cn1h0hnldug1ekgf4qtc)

somi:
	echo "Старт сборки контейнера СОМИ $(IMAGE_NAME):$(IMAGE_VERSION), OHIF $(SOMI_OHIF_VERSION)"
	docker build \
	    --pull \
	    --build-arg SOMI_VERSION=$(SOMI_VERSION) \
	    --build-arg SOMI_GIT_COMMIT=$(SOMI_GIT_COMMIT) \
	    --build-arg SOMI_OHIF_VERSION=$(SOMI_OHIF_VERSION) \
	    -t $(IMAGE_NAME):$(IMAGE_VERSION) \
	    -t $(IMAGE_NAME):latest .

push:
	echo "Старт выгрузки контейнера СОМИ $(IMAGE_NAME):latest (OHIF $(SOMI_OHIF_VERSION)) в $(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker tag $(IMAGE_NAME):latest "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker tag $(IMAGE_NAME):latest "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):latest"
	docker push "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):$(IMAGE_VERSION)"
	docker push "$(REGISTRY)/$(REGISTRY_PATH)/$(IMAGE_NAME):latest"

scout:
	docker run --rm \
	    -v /var/run/docker.sock:/var/run/docker.sock \
	    docker/scout-cli quickview $(IMAGE_NAME):latest
