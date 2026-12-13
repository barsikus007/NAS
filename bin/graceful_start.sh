#!/bin/sh
set -e

docker compose up --detach --wait traefik traefik-plugins organizr lldap authelia-redis authelia crowdsec loki nextcloud-aio-mastercontainer
docker compose up --detach --wait grafana alloy
docker compose up --detach --wait whoami transmission jellyfin lampac tubesync syncthing
docker compose up --detach --wait portainer whatsupdocker glances scrutiny
# wait for low load
docker compose up --detach --wait gitlab rustdesk-hbbr rustdesk-hbbs
docker compose up --detach --wait notes browser home-assistant
