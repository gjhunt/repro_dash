# repro_dash: build and run the analysis workspace image.
# Override any variable on the command line, e.g.
#   make run PORT=9000
#   make run-mount MOUNT=~/projects/my-analysis
#   make build ENGINE=docker NOCACHE=1

# Personal settings and extra targets go in local.mk (gitignored).
# It is read first, so anything it sets wins over the defaults below.
-include local.mk

ENGINE         ?= podman
IMAGE          ?= docker.io/gjhunt/repro_dash
UBUNTU_VERSION ?= 26.04
TAG            ?= $(UBUNTU_VERSION)
NAME           ?= repro_dash
PORT           ?= 8080
MOUNT          ?= $(HOME)/repro_data
MOUNT_TARGET   ?= /home/repro/work
# Empty means the host's own platform. Only linux/amd64 builds today.
PLATFORM       ?=
# Set NOCACHE=1 to rebuild every layer from scratch
NOCACHE        ?=
# e.g. USERNS=keep-id with rootless Podman, so mounted files stay yours
USERNS         ?=
# Anything else to pass to "run", e.g. RUN_ARGS="-e USE_PASS=false"
RUN_ARGS       ?=
HTTPS          ?= false

BUILD_FLAGS = $(if $(PLATFORM),--platform $(PLATFORM)) \
              $(if $(filter 1 true yes,$(NOCACHE)),--no-cache)
RUN_FLAGS   = --rm -it --name $(NAME) \
              -p 127.0.0.1:$(PORT):8080 -e HOST_PORT=$(PORT) \
              -e USE_HTTPS=$(HTTPS) \
              $(if $(USERNS),--userns=$(USERNS)) $(RUN_ARGS)

.DEFAULT_GOAL := help
.PHONY: help build build-root run run-https run-mount

help:
	@echo "make build        build $(IMAGE):$(TAG)"
	@echo "make build-root   build $(IMAGE):$(TAG)-root (everything runs as root)"
	@echo "make run          run it over http on 127.0.0.1:$(PORT)"
	@echo "make run-https    run it over https (self-signed certificate)"
	@echo "make run-mount    run it with $(MOUNT) mounted at $(MOUNT_TARGET)"
	@echo "Variables: ENGINE IMAGE TAG NAME PORT MOUNT MOUNT_TARGET PLATFORM NOCACHE USERNS RUN_ARGS HTTPS"

build:
	$(ENGINE) build $(BUILD_FLAGS) -t $(IMAGE):$(TAG) .

build-root:
	$(ENGINE) build $(BUILD_FLAGS) \
		--build-arg CONTAINER_USER=root \
		--build-arg CONTAINER_UID=0 \
		--build-arg CONTAINER_GID=0 \
		--build-arg CONTAINER_HOME=/root \
		-t $(IMAGE):$(TAG)-root .

run:
	$(ENGINE) run $(RUN_FLAGS) $(IMAGE):$(TAG)

run-https: HTTPS = true
run-https: run

run-mount:
	mkdir -p $(MOUNT)
	$(ENGINE) run $(RUN_FLAGS) -v $(MOUNT):$(MOUNT_TARGET) $(IMAGE):$(TAG)
