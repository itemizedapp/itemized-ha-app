#!/bin/sh
# Builds the wrapper and verifies startup, Ingress rendering, Home Assistant
# header authentication, slug-derived label URLs, and persistence against a
# temporary /data directory.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
IMAGE="${IMAGE:-itemized-ha-app:smoke}"
SMOKE_PORT="${SMOKE_PORT:-18080}"
PLATFORM="${PLATFORM:-}"
BUILD_FROM="${BUILD_FROM:-}"
CONTAINER="itemized-ha-smoke-$$"
DATA=$(mktemp -d "${TMPDIR:-/tmp}/itemized-smoke.XXXXXX")
# Match the container's runtime user to the invoking user so the bind-mounted
# data directory stays accessible for the persistence check (CI runners are
# not UID 1000).
PUID="$(id -u)"
PGID="$(id -g)"

cleanup() {
    docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
    rm -rf "$DATA"
}
trap cleanup EXIT INT TERM

start_container() {
    if [ -n "$PLATFORM" ]; then
        docker run -d --name "$CONTAINER" --platform "$PLATFORM" \
            "$@" -e PUID="$PUID" -e PGID="$PGID" \
            -p "127.0.0.1:${SMOKE_PORT}:8080" \
            -v "$DATA:/data" \
            "$IMAGE" >/dev/null
    else
        docker run -d --name "$CONTAINER" \
            "$@" -e PUID="$PUID" -e PGID="$PGID" \
            -p "127.0.0.1:${SMOKE_PORT}:8080" \
            -v "$DATA:/data" \
            "$IMAGE" >/dev/null
    fi
}

stop_container() {
    docker stop "$CONTAINER" >/dev/null
    docker rm "$CONTAINER" >/dev/null
}

wait_for_up() {
    attempts=0
    until curl -fsS "http://127.0.0.1:${SMOKE_PORT}/up" >/dev/null 2>&1; do
        attempts=$((attempts + 1))
        if [ "$attempts" -ge 60 ]; then
            printf 'FAIL: /up did not become healthy\n' >&2
            docker logs "$CONTAINER" >&2 || true
            exit 1
        fi
        sleep 1
    done
    printf 'PASS: /up returned 200\n'
}

printf 'Building %s...\n' "$IMAGE"
set -- -t "$IMAGE"
if [ -n "$PLATFORM" ]; then
    set -- --platform "$PLATFORM" "$@"
fi
if [ -n "$BUILD_FROM" ]; then
    set -- --build-arg "BUILD_FROM=$BUILD_FROM" "$@"
fi
docker build "$@" "$ROOT/itemized"

# Local mode: verify Ingress rendering and persistence.
printf '{"auth_mode": "local", "base_url": "", "trust_proxy": false}\n' >"$DATA/options.json"
printf 'Starting local-mode container on 127.0.0.1:%s...\n' "$SMOKE_PORT"
start_container
wait_for_up

body=$(curl -fsS \
    -H "X-Ingress-Path: /api/hassio_ingress/testtoken" \
    "http://127.0.0.1:${SMOKE_PORT}/")
expected='<meta name="itemized-base-path" content="/api/hassio_ingress/testtoken">'
if printf '%s' "$body" | grep -Fq "$expected"; then
    printf 'PASS: Ingress base path rendered in local mode\n'
else
    printf 'FAIL: response did not contain %s\n' "$expected" >&2
    exit 1
fi

stop_container
if [ -f "$DATA/itemized.db" ]; then
    printf 'PASS: /data/itemized.db persisted\n'
else
    printf 'FAIL: /data/itemized.db was not created\n' >&2
    exit 1
fi

# Home Assistant mode: verify trusted header auth and the slug-derived label URL.
printf '{"auth_mode": "home_assistant", "base_url": "", "trust_proxy": false}\n' >"$DATA/options.json"
printf 'Starting Home Assistant mode container on 127.0.0.1:%s...\n' "$SMOKE_PORT"
start_container \
    -e HA_TRUSTED_PROXIES="127.0.0.1/32" \
    -e HA_APP_SLUG="727c692a_itemized"
wait_for_up

status=$(docker exec "$CONTAINER" curl -fsS \
    -H "X-Remote-User-Id: smoke-admin" \
    -H "X-Remote-User-Name: smoke" \
    -H "X-Remote-User-Groups: system-admin" \
    http://127.0.0.1:8080/api/auth/status)
if printf '%s' "$status" | jq -e \
    '.auth_mode == "home_assistant" and .user.role == "admin"' >/dev/null; then
    printf 'PASS: trusted Home Assistant headers authenticated an admin\n'
else
    printf 'FAIL: unexpected auth status: %s\n' "$status" >&2
    exit 1
fi

settings=$(docker exec "$CONTAINER" curl -fsS \
    -H "X-Remote-User-Id: smoke-admin" \
    -H "X-Remote-User-Name: smoke" \
    -H "X-Remote-User-Groups: system-admin" \
    -H "X-Forwarded-Host: ha.example.com" \
    -H "X-Forwarded-Proto: https" \
    http://127.0.0.1:8080/api/settings)
if printf '%s' "$settings" | jq -e \
    '.base_url == "https://ha.example.com/app/727c692a_itemized"' >/dev/null; then
    printf 'PASS: slug-derived Home Assistant label URL\n'
else
    printf 'FAIL: unexpected base URL: %s\n' "$settings" >&2
    exit 1
fi

stop_container
if [ -f "$DATA/itemized.db" ]; then
    printf 'PASS: /data/itemized.db persisted across auth modes\n'
else
    printf 'FAIL: /data/itemized.db missing after Home Assistant mode\n' >&2
    exit 1
fi

printf 'Smoke test passed.\n'
