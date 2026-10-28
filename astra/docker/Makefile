all: somi

SOMI_VERSION=4.5.0-49
SOMI_GIT_COMMIT=813f56c922da42fca35a53371a0ae139158d49d9
SOMI_OHIF_VERSION=3.13.13-1
IMAGE_NAME=somi
IMAGE_VERSION=$(if $(SOMI_GIT_COMMIT),$(SOMI_VERSION)-sha-$(SOMI_GIT_COMMIT),$(SOMI_VERSION))

somi:
	docker build \
	    --build-arg SOMI_VERSION=$(SOMI_VERSION) \
	    --build-arg SOMI_GIT_COMMIT=$(SOMI_GIT_COMMIT) \
	    --build-arg SOMI_OHIF_VERSION=$(SOMI_OHIF_VERSION) \
	    -t $(IMAGE_NAME):$(IMAGE_VERSION) \
	    -t $(IMAGE_NAME):latest .

scout:
	docker run --rm \
	    -v /var/run/docker.sock:/var/run/docker.sock \
	    docker/scout-cli quickview somi:latest
