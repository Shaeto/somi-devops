#!/usr/bin/bash

yc compute instance create-with-container \
    --name somi-demo-docker-compose-vm \
    --zone ru-central1-a \
    --create-boot-disk size=30 \
    --network-interface subnet-name=default-ru-central1-a,nat-ip-version=ipv4 \
    --docker-compose-file somi-demo-docker-compose.yaml \
    --ssh-key ~/.ssh/id_rsa.pub
