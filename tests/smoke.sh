#!/bin/sh
# Builds the wrapper and verifies startup, Ingress rendering, and database
# persistence against a temporary /data directory.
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

printf '{"base_url": "", "trust_proxy": false}\n' >"$DATA/options.json"

printf 'Building %s...\n' "$IMAGE"
set -- -t "$IMAGE"
if [ -n "$PLATFORM" ]; then
    set -- --platform "$PLATFORM" "$@"
fi
if [ -n "$BUILD_FROM" ]; then
    set -- --build-arg "BUILD_FROM=$BUILD_FROM" "$@"
fi
docker build "$@" "$ROOT/itemized"

printf 'Starting container on 127.0.0.1:%s...\n' "$SMOKE_PORT"
if [ -n "$PLATFORM" ]; then
    docker run -d --name "$CONTAINER" --platform "$PLATFORM" \
        -e PUID="$PUID" -e PGID="$PGID" \
        -p "127.0.0.1:${SMOKE_PORT}:8080" \
        -v "$DATA:/data" \
        "$IMAGE" >/dev/null
else
    docker run -d --name "$CONTAINER" \
        -e PUID="$PUID" -e PGID="$PGID" \
        -p "127.0.0.1:${SMOKE_PORT}:8080" \
        -v "$DATA:/data" \
        "$IMAGE" >/dev/null
fi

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

body=$(curl -fsS \
    -H "X-Ingress-Path: /api/hassio_ingress/testtoken" \
    "http://127.0.0.1:${SMOKE_PORT}/")
expected='<meta name="itemized-base-path" content="/api/hassio_ingress/testtoken">'
if printf '%s' "$body" | grep -Fq "$expected"; then
    printf 'PASS: Ingress base path rendered\n'
else
    printf 'FAIL: response did not contain %s\n' "$expected" >&2
    exit 1
fi

docker stop "$CONTAINER" >/dev/null
if [ -f "$DATA/itemized.db" ]; then
    printf 'PASS: /data/itemized.db persisted\n'
else
    printf 'FAIL: /data/itemized.db was not created\n' >&2
    exit 1
fi

printf 'Smoke test passed.\n'
