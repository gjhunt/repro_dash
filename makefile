.PHONY: run build all

CONTAINER_NAME := analysis
BUILD_TAG := -dev
PORT := 8080

all: 
	@echo "Stop."

run_https:
	podman run --rm -it \
		-p 127.0.0.1:8080:8080 \
		-e USE_HTTPS=true \
		-e USE_PASS=true \
		--name $(CONTAINER_NAME) gjhunt/repro_dash:24.04$(BUILD_TAG)

run_http:
	podman run --rm -it \
		-p 127.0.0.1:$(PORT):8080 \
		-e USE_HTTPS=false \
		-e USE_PASS=false \
		--name $(CONTAINER_NAME) gjhunt/repro_dash:24.04$(BUILD_TAG)
run_v:
	podman run --rm -it \
		-p 127.0.0.1:8080:8080 \
		--name $(CONTAINER_NAME) \
		-e USE_HTTPS=true \
		-e USE_PASS=true \
		-e HOST_UID=$(id -u) \
		-e HOST_GID=$(id -g) \
		--userns=keep-id \
		-v /home/greg/Desktop/test_dir:/home/rep/test_dir \
		gjhunt/repro_dash:24.04$(BUILD_TAG)

build:
	podman build -t gjhunt/repro_dash:24.04$(BUILD_TAG) .

build-nc:
	podman build --no-cache -t gjhunt/repro_dash:24.04$(BUILD_TAG) .	

push:
	podman tag gjhunt/repro_dash:24.04$(BUILD_TAG) docker.io/gjhunt/repro_dash:24.04$(BUILD_TAG)
	podman push docker.io/gjhunt/repro_dash:24.04$(BUILD_TAG)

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
