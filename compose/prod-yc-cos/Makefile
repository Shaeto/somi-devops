all: user-data.yaml

user-data.yaml: user-data.yaml.tmpl build-user-data.sh
	./build-user-data.sh user-data.yaml.tmpl ./init.d user-data.yaml
