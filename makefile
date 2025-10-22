.PHONY: run build all

CONTAINER_NAME := analysis
BUILD_TAG := -dev
PORT := 8080

all: 
	make build && make run 

run:
	podman run --rm -it \
		-p 127.0.0.1:$(PORT):80 \
		--name $(CONTAINER_NAME) gjhunt/repro_dash:24.04$(BUILD_TAG)

build:
	podman build -t gjhunt/repro_dash:24.04$(BUILD_TAG) .

build-nc:
	podman build --no-cache -t gjhunt/repro_dash:24.04$(BUILD_TAG) .	

push:
	podman tag gjhunt/repro_dash:24.04$(BUILD_TAG) docker.io/gjhunt/repro_dash:24.04$(BUILD_TAG)
	podman push docker.io/gjhunt/repro_dash:24.04$(BUILD_TAG)
