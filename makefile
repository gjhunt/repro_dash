.PHONY: run build all

CONTAINER_NAME := test_container
BUILD_TAG := -dev
UBUNTU_VERSION := 26.04
# Host port for the dashboard and host folder for the run_v* mounts.
# Override per run, e.g. make run_http PORT=9000 MOUNT=~/data
PORT ?= 8080
MOUNT ?= /home/greg/Desktop/test_dir

all: 
	@echo "Stop."

run_https:
	podman run --rm -it \
		-p 127.0.0.1:$(PORT):8080 \
		-e HOST_PORT=$(PORT) \
		-e USE_HTTPS=true \
		-e USE_PASS=true \
		--name $(CONTAINER_NAME) gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)

run_http:
	podman run --rm -it \
		-p 127.0.0.1:$(PORT):8080 \
		-e HOST_PORT=$(PORT) \
		-e USE_HTTPS=false \
		-e USE_PASS=true \
		--name $(CONTAINER_NAME) gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)
run_v:
	podman run --rm -it \
		-p 127.0.0.1:$(PORT):8080 \
		-e HOST_PORT=$(PORT) \
		--name $(CONTAINER_NAME) \
		-e USE_HTTPS=false \
		-e USE_PASS=true \
		-v $(MOUNT):/home/repro/test_dir \
		gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)

run_v_keepid:
	podman run --rm -it \
		-p 127.0.0.1:$(PORT):8080 \
		-e HOST_PORT=$(PORT) \
		--name $(CONTAINER_NAME) \
		-e USE_HTTPS=false \
		-e USE_PASS=true \
		--userns=keep-id \
		-v $(MOUNT):/home/repro/test_dir \
		gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)


run_v_nouserns:
	podman run --rm -it \
		-p 127.0.0.1:$(PORT):8080 \
		-e HOST_PORT=$(PORT) \
		--name $(CONTAINER_NAME) \
		-e USE_HTTPS=true \
		-e USE_PASS=true \
		-e HOST_UID=$$(id -u) \
		-e HOST_GID=$$(id -g) \
		-v $(MOUNT):/home/repro/test_dir \
		gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)

build-repro:
	podman build \
		--build-arg CONTAINER_USER=repro \
		--build-arg CONTAINER_UID=1000 \
		--build-arg CONTAINER_GID=1000 \
		--build-arg CONTAINER_HOME=/home/repro \
		 -t gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG) .

build-root:
	podman build \
		--build-arg CONTAINER_USER=root \
		--build-arg CONTAINER_UID=0 \
		--build-arg CONTAINER_GID=0 \
		--build-arg CONTAINER_HOME=/root \
		 -t gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)-root .

build-nc:
	podman build --no-cache -t gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG) .	

push:
	podman tag gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG) docker.io/gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)
	podman push docker.io/gjhunt/repro_dash:$(UBUNTU_VERSION)$(BUILD_TAG)

checkp:
	podman port $(CONTAINER_NAME) | while read line; do \
	    mapping=$$(echo $$line | awk -F'->' '{print $$2}' | xargs); \
	    host_ip=$$(echo $$mapping | awk -F':' '{print $$1}'); \
	    host_port=$$(echo $$mapping | awk -F':' '{print $$2}'); \
	    if [ "$$host_ip" = "127.0.0.1" ]; then \
	        echo "Port $$host_port bound only to localhost"; \
	    else \
	        echo "Port $$host_port exposed publicly on $$host_ip"; \
	    fi; \
	done
