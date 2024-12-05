.PHONY: run build all

all: 
	make build && make run 

run:
	podman run --rm -it \
		-p 127.0.0.1:8887:8887 \
		-p 127.0.0.1:8888:8888 \
		-p 127.0.0.1:8886:80 \
		-p 127.0.0.1:5901:5901 \
		--name analysis gjhunt/desktop

build:
	podman build -t gjhunt/desktop .
