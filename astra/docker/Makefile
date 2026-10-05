all: somi

somi:
	docker build --pull -t somi:ci .

scout:
	docker run --rm \
	    -v /var/run/docker.sock:/var/run/docker.sock \
	    docker/scout-cli quickview somi:latest
