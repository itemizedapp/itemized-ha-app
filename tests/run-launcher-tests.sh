#!/bin/sh
# Exercises the launcher against option fixtures without Docker. Each case
# asserts the exact environment contract passed to the upstream entrypoint.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
LAUNCHER="$ROOT/itemized/rootfs/usr/local/bin/run.sh"
STUB="$ROOT/tests/exec-stub.sh"
FIXTURES="$ROOT/tests/fixtures"
CURL_OK="$ROOT/tests/curl-stub.sh"
CURL_FAIL="$ROOT/tests/curl-fail.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/itemized-launcher.XXXXXX")
trap 'rm -rf "$TMP"' EXIT INT TERM

PASS=0
FAIL=0

pass() {
    PASS=$((PASS + 1))
    printf 'PASS: %s\n' "$1"
}

fail() {
    FAIL=$((FAIL + 1))
    printf 'FAIL: %s\n' "$1" >&2
}

run_launcher() {
    options_file=$1
    curl_bin=${2:-$CURL_OK}
    env -u PORT -u DB_PATH -u TRUST_INGRESS_HEADER -u TRUST_PROXY -u BASE_URL \
        -u AUTH_MODE -u HA_APP_SLUG -u SUPERVISOR_TOKEN \
        OPTIONS_FILE="$options_file" ITEMIZED_EXEC="$STUB" CURL="$curl_bin" \
        SUPERVISOR_SOCKET="$TMP/supervisor.sock" \
        "$LAUNCHER"
}

assert_line() {
    case_name=$1
    output=$2
    expected=$3
    if printf '%s\n' "$output" | grep -Fxq "$expected"; then
        pass "$case_name: $expected"
    else
        fail "$case_name: expected '$expected'"
        printf '  got:\n%s\n' "$output" >&2
    fi
}

assert_failure() {
    case_name=$1
    options_file=$2
    expected_message=$3

    if output=$(run_launcher "$options_file" 2>&1); then
        fail "$case_name: launcher exited zero"
        printf '  output:\n%s\n' "$output" >&2
    elif ! printf '%s\n' "$output" | grep -Fq "$expected_message"; then
        fail "$case_name: expected message '$expected_message'"
        printf '  output:\n%s\n' "$output" >&2
    else
        pass "$case_name"
    fi
}

assert_defaults() {
    case_name=$1
    output=$2
    assert_line "$case_name" "$output" "PORT=8080"
    assert_line "$case_name" "$output" "DB_PATH=/data/itemized.db"
    assert_line "$case_name" "$output" "TRUST_INGRESS_HEADER=true"
    assert_line "$case_name" "$output" "AUTH_MODE=home_assistant"
    assert_line "$case_name" "$output" "TRUST_PROXY=true"
    assert_line "$case_name" "$output" "HA_APP_SLUG=727c692a_itemized"
    assert_line "$case_name" "$output" "BASE_URL=__UNSET__"
}

# Missing options file.
assert_defaults "missing options file" "$(run_launcher "$TMP/does-not-exist.json")"

# Empty options file (for example a truncated write).
: >"$TMP/empty.json"
assert_defaults "empty options file" "$(run_launcher "$TMP/empty.json")"

# Valid JSON with no option keys.
assert_defaults "empty object" "$(run_launcher "$FIXTURES/empty-object.json")"

# Home Assistant mode forces proxy trust even when the option is false.
out=$(run_launcher "$FIXTURES/empty-object.json")
assert_line "home_assistant trust" "$out" "TRUST_PROXY=true"

# Local mode defaults.
out=$(run_launcher "$FIXTURES/local-default.json")
assert_line "local defaults" "$out" "AUTH_MODE=local"
assert_line "local defaults" "$out" "TRUST_PROXY=false"
assert_line "local defaults" "$out" "HA_APP_SLUG=__UNSET__"
assert_line "local defaults" "$out" "BASE_URL=__UNSET__"

# Local mode with base URL and proxy trust, including surrounding whitespace.
out=$(run_launcher "$FIXTURES/local.json")
assert_line "local populated" "$out" "AUTH_MODE=local"
assert_line "local populated" "$out" "BASE_URL=https://home.example.com/itemized"
assert_line "local populated" "$out" "TRUST_PROXY=true"
assert_line "local populated" "$out" "HA_APP_SLUG=__UNSET__"

# Populated options without auth_mode default to Home Assistant mode.
out=$(run_launcher "$FIXTURES/populated.json")
assert_line "populated" "$out" "PORT=8080"
assert_line "populated" "$out" "DB_PATH=/data/itemized.db"
assert_line "populated" "$out" "TRUST_INGRESS_HEADER=true"
assert_line "populated" "$out" "AUTH_MODE=home_assistant"
assert_line "populated" "$out" "HA_APP_SLUG=727c692a_itemized"
assert_line "populated" "$out" "BASE_URL=https://home.example.com/itemized"
assert_line "populated" "$out" "TRUST_PROXY=true"

# Slug lookup failure leaves HA_APP_SLUG unset and still starts.
if output=$(run_launcher "$FIXTURES/empty-object.json" "$CURL_FAIL" 2>&1); then
    assert_line "slug lookup failure" "$output" "HA_APP_SLUG=__UNSET__"
    if printf '%s\n' "$output" | grep -Fq "could not discover"; then
        pass "slug lookup failure: warning logged"
    else
        fail "slug lookup failure: warning missing"
    fi
else
    fail "slug lookup failure: launcher exited non-zero"
fi

# Null values fall back to defaults.
out=$(run_launcher "$FIXTURES/null-values.json")
assert_line "null values" "$out" "AUTH_MODE=home_assistant"
assert_line "null values" "$out" "BASE_URL=__UNSET__"
assert_line "null values" "$out" "TRUST_PROXY=true"

# Whitespace-only base URL is omitted.
out=$(run_launcher "$FIXTURES/whitespace.json")
assert_line "whitespace base_url" "$out" "BASE_URL=__UNSET__"

# Shell metacharacters stay literal and nothing executes; string "true" is not
# accepted as a JSON boolean for trust_proxy in local mode.
sentinel="$TMP/injected"
sed "s|CONTROL_FILE_PLACEHOLDER|$sentinel|g" \
    "$FIXTURES/metacharacters.json" >"$TMP/metacharacters.json"
out=$(run_launcher "$TMP/metacharacters.json")
expected="BASE_URL=https://example.com/p\$(touch ${sentinel});\`echo pwned\`;\"quoted\""
assert_line "metacharacters" "$out" "$expected"
assert_line "metacharacters" "$out" "TRUST_PROXY=false"
if [ -e "$sentinel" ]; then
    fail "metacharacters: command substitution executed"
else
    pass "metacharacters: no command executed"
fi

# Control characters are rejected.
assert_failure "control characters" "$FIXTURES/control-characters.json" \
    "base_url contains control characters"

# Malformed JSON fails visibly.
assert_failure "invalid JSON" "$FIXTURES/invalid-json.json" "invalid JSON in"

# Unsupported auth mode fails visibly.
assert_failure "invalid auth mode" "$FIXTURES/invalid-auth-mode.json" \
    "auth_mode must be 'home_assistant' or 'local'"

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
