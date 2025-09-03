.PHONY: run build all

BUILD_TAG := -dev

all: 
	make build && make run 

run:
	podman run --rm -it \
		-p 127.0.0.1:8887:8887 \
		-p 127.0.0.1:8888:8888 \
		-p 127.0.0.1:8886:80 \
		-p 127.0.0.1:5901:5901 \
		-p 127.0.0.1:8885:8787 \
		--name repro_dash gjhunt/repro_dash:24.04$(BUILD_TAG)

build:
	podman build -t gjhunt/repro_dash:24.04$(BUILD_TAG) .

build-nc:
	podman build --no-cache -t gjhunt/repro_dash:24.04$(BUILD_TAG) .	
