# NAS

> [!IMPORTANT]
> The NAS stack now runs on [NixOS](https://github.com/barsikus007/config/tree/master/nix/hosts/NAS)

## Install

1. Install docker (ex: `curl -fsSL https://get.docker.com | sh`)
2. Copy `*.env.example` files to `*.env` and edit
3. Edit `compose.yaml` templates at the beginning
4. Create `APPDATA_VOLUME` and `STORAGE_VOLUME` folders/mountpoints
   <!-- Copy `apps/` to your folder specified in `APPDATA_VOLUME` env var -->
5. Open `80`, `443` (traefik entrypoints), `3478` (nextcloud-talk entrypoint) and `51413` (transmission seeding) ports in router and firewall
6. `docker compose up -d --build && sudo chown -R --reference=${HOME} ${APPDATA_VOLUME}/*`
   1. Use  `docker compose up -d --build --wait` or `./bin/graceful_start.sh` to start
   2. Change the ownership of the files under `APPDATA_VOLUME` (e.g. `source .env && sudo chown -R --reference=${HOME} ${APPDATA_VOLUME}/*`) immediately after volume creation
7. Wait for containers to be in a healthy state, then stop some of them to patch `docker compose stop organizr && ./bin/appdata_patcher.sh && docker compose up -d organizr`
8. Configure web applications manually as indicated in the section below

### P.S

- devices: compose sections
  - adapt `jellyfin` compose config to your hardware decoders
  - add your disks to `scrutiny` compose config

## GUI configuration

- LLDAP `lldap.${HOST}`
  - Setup Organizr to pass auth on lldap endpoint if needed
  - Create users
- NextCloud AIO `aio-cloud.${HOST}`
  - Specify `cloud.${HOST}` in certain field
  - Change TZ
  - Specify apps to install and install
    - I prefer to enable all except ClamAV (antivirus) and Docker Socket Proxy
  - Specify backup location `/tank/storage/backups/dirs/nextcloud` and generate password
- NextCloud `cloud.${HOST}`
  - `/settings`
    - `/apps/disabled`
      - `/files_external` Enable `External storage support` app
      - `/user_ldap`Enable `LDAP user and group backend` app
    - `/admin/externalstorages`
      - Storage;Local;None;/tank/storage;All users
    - `/admin/ldap`
      - [setup](https://github.com/lldap/lldap/blob/main/example_configs/nextcloud.md)
    - `/admin/overview` Create backup in AIO after setup
- Organizr `${HOST}`
  - LDAP `/#settings-settings-main` => `Authentication` => set `Bind Password`
  - Setup tabs
- JellyFin `media.${HOST}`
  - `/web/index.html#!`
    - `/addplugin.html?name=LDAP%20Authentication`
      - Install LDAP plugin
      - `/dashboard.html` Shutdown (docker will reboot jellyfin)
      - `/configurationpage?name=LDAP-Auth`
      - [setup](https://github.com/lldap/lldap/blob/main/example_configs/jellyfin.md)
    - `/networking.html` Allow remote connections to this server
  - Add Media Libraries
- Home Assistant `home.${HOST}`
  - Auth
  - [configure the reverse proxy](https://www.home-assistant.io/integrations/http/#reverse-proxies)

## Attack surface

- WAN => fail2ban => docker network
  - 80,443/tcp traefik
    - 80 is redirected to 443
    - 443 refer to docker-hosted services
      - whoami.${HOST} (for testing purposes)
      - media.${HOST} -> jellyfin (for non-web apps)
      - cloud.${HOST} -> nextcloud (for non-web apps)
      - home.${HOST} -> home-assistant (for non-web apps)
      - auth.${HOST} -> authelia
      - lampac.${HOST} -> Lampac
      - notes.${HOST} -> Quartz
      - rest services use authelia auth
  - 3478/all nextcloud-talk
  - 21114-21119/tcp,21116/udp rustdesk
  - 22000/all syncthing
  - 22222/tcp GitLab SSH
  - 51413/all transmission
- LAN => docker network
  - 8096 jellyfin webUI
  - 1900/udp jellyfin service discovery (DNLA)
  - 7359/udp jellyfin client discovery
  - 21027/udp syncthing client discovery

## Notes

- Folder structure for media system is:
  - `${STORAGE_VOLUME}/downloads/`
    - `${STORAGE_VOLUME}/downloads/{,in}complete` for downloads
    - `${STORAGE_VOLUME}/downloads/torrents` for torrent files
    - `${STORAGE_VOLUME}/downloads/media` for jellyfin managed media
- Transmission alt speed enabled due to broken pcie on rock-3a to reduce overload
- Target of this build is AMD64
  - It was ARM64 before, but I fucked enough with my rock-3a
- CrowdSec cheatsheet
  - `docker compose exec crowdsec cscli metrics`
  - `docker compose exec crowdsec cscli alerts list`
  - `docker compose exec crowdsec cscli decisions list`
    - `docker compose exec crowdsec cscli decisions delete -i x.x.x.x`

## References

- [Цикл статей: построение защищённого NAS, либо домашнего мини-сервера](https://habr.com/ru/articles/359346/)
