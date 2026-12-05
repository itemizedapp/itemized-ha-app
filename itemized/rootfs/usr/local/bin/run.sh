#!/bin/sh
# Translates Home Assistant App options into itemized's environment contract,
# then hands off to the upstream entrypoint so itemized remains PID 1.
set -eu

OPTIONS_FILE="${OPTIONS_FILE:-/data/options.json}"
ITEMIZED_EXEC="${ITEMIZED_EXEC:-/usr/local/bin/docker-entrypoint.sh}"

log() {
    printf '%s\n' "itemized-app: $*" >&2
}

die() {
    log "ERROR: $*"
    exit 1
}

options='{}'
if [ -e "$OPTIONS_FILE" ]; then
    [ -f "$OPTIONS_FILE" ] || die "$OPTIONS_FILE is not a regular file"
    if [ -s "$OPTIONS_FILE" ]; then
        options="$(cat "$OPTIONS_FILE")" || die "cannot read $OPTIONS_FILE"
    fi
fi

printf '%s' "$options" | jq -e 'type == "object"' >/dev/null 2>&1 \
    || die "invalid JSON in $OPTIONS_FILE; expected an object"

# Non-string base_url values are rejected; null and missing mean unset.
if ! printf '%s' "$options" | jq -e '
    if .base_url == null then true
    else (.base_url | type) == "string" end
' >/dev/null 2>&1; then
    die "base_url must be a string or null"
fi

# Trim surrounding whitespace before checking for control characters, so a
# value that is only whitespace counts as unset.
base_url="$(printf '%s' "$options" | jq -r '
    if .base_url == null then ""
    else .base_url | gsub("^\\s+|\\s+$"; "") end
')"

case "$base_url" in
    *[[:cntrl:]]*)
        die "base_url contains control characters"
        ;;
esac

if printf '%s' "$options" | jq -e '.trust_proxy == true' >/dev/null 2>&1; then
    trust_proxy=true
else
    trust_proxy=false
fi

export PORT=8080
export DB_PATH=/data/itemized.db
export TRUST_INGRESS_HEADER=true
export TRUST_PROXY="$trust_proxy"

if [ -n "$base_url" ]; then
    export BASE_URL="$base_url"
else
    unset BASE_URL
fi

[ -x "$ITEMIZED_EXEC" ] || die "executable not found: $ITEMIZED_EXEC"

exec "$ITEMIZED_EXEC"
