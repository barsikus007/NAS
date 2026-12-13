#!/usr/bin/env bash

(
set -e
set -o allexport
# shellcheck source=/dev/null
source ./.env
set +o allexport

: "${APPDATA_VOLUME:?}" "${HOST:?}" "${LDAP_HOST:?}" "${LDAP_BIND_ADMIN:?}"
TRAEFIK_IP=$(docker inspect --format '{{with .NetworkSettings.Networks.nas_default}}{{.IPAddress}}{{end}}' traefik)
if [[ ! $TRAEFIK_IP =~ ^[0-9]+(\.[0-9]+){3}$ ]]; then
    printf 'Traefik has no IPv4 address on nas_default\n' >&2
    exit 1
fi

FILE=$APPDATA_VOLUME/organizr/www/organizr/data/config/config.php
printf 'Patching %s\n' "$FILE"

# escape PHP single-quoted strings before the sed replacement
escape() {
    local value=${1//\\/\\\\}
    value=${value//\'/\\\'}
    printf '%s' "$value" | sed 's/[\\&|]/\\&/g'
}

LDAP_HOST=$(escape "$LDAP_HOST")
LDAP_BIND_ADMIN=$(escape "$LDAP_BIND_ADMIN")
HOST=$(escape "$HOST")

sed --in-place "
s|'authBackend' => ''|'authBackend' => 'ldap'|g
s|'authBackendHost' => ''|'authBackendHost' => 'ldap://lldap'|g
s|'authBackendHostPrefix' => ''|'authBackendHostPrefix' => 'cn='|g
s|'authBackendHostSuffix' => ''|'authBackendHostSuffix' => ',ou=people,$LDAP_HOST'|g
s|'authBaseDN' => ''|'authBaseDN' => 'cn=%s,$LDAP_HOST'|g
s|'authType' => 'internal'|'authType' => 'both'|g
s|'ldapBindUsername' => ''|'ldapBindUsername' => 'cn=$LDAP_BIND_ADMIN,ou=people,$LDAP_HOST'|g
s|'ldapType' => '1'|'ldapType' => '2'|g
s|'authProxyEnabled' => false|'authProxyEnabled' => true|g
s|'authProxyHeaderName' => ''|'authProxyHeaderName' => 'Remote-User'|g
s|'authProxyHeaderNameEmail' => ''|'authProxyHeaderNameEmail' => 'Remote-Email'|g
s|'authProxyLogoutURL' => ''|'authProxyLogoutURL' => 'https://auth.$HOST/logout'|g
s|'authProxyOverrideLogout' => false|'authProxyOverrideLogout' => true|g
s|'authProxyWhitelist' => ''|'authProxyWhitelist' => '$TRAEFIK_IP'|g
" "$FILE"

printf 'Patched %s successfully\n' "$FILE"
)
