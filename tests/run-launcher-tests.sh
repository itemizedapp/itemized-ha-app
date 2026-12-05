#!/bin/sh
# Exercises the launcher against option fixtures without Docker. Each case
# asserts the exact environment contract passed to the upstream entrypoint.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
LAUNCHER="$ROOT/itemized/rootfs/usr/local/bin/run.sh"
STUB="$ROOT/tests/exec-stub.sh"
FIXTURES="$ROOT/tests/fixtures"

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
    env -u PORT -u DB_PATH -u TRUST_INGRESS_HEADER -u TRUST_PROXY -u BASE_URL \
        OPTIONS_FILE="$options_file" ITEMIZED_EXEC="$STUB" "$LAUNCHER"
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
    assert_line "$case_name" "$output" "BASE_URL=__UNSET__"
    assert_line "$case_name" "$output" "TRUST_PROXY=false"
}

# Missing options file.
assert_defaults "missing options file" "$(run_launcher "$TMP/does-not-exist.json")"

# Empty options file (for example a truncated write).
: >"$TMP/empty.json"
assert_defaults "empty options file" "$(run_launcher "$TMP/empty.json")"

# Valid JSON with no option keys.
assert_defaults "empty object" "$(run_launcher "$FIXTURES/empty-object.json")"

# Populated options, including surrounding whitespace to trim.
out=$(run_launcher "$FIXTURES/populated.json")
assert_line "populated" "$out" "PORT=8080"
assert_line "populated" "$out" "DB_PATH=/data/itemized.db"
assert_line "populated" "$out" "TRUST_INGRESS_HEADER=true"
assert_line "populated" "$out" "BASE_URL=https://home.example.com/itemized"
assert_line "populated" "$out" "TRUST_PROXY=true"

# Null values fall back to defaults.
out=$(run_launcher "$FIXTURES/null-values.json")
assert_line "null values" "$out" "BASE_URL=__UNSET__"
assert_line "null values" "$out" "TRUST_PROXY=false"

# Whitespace-only base URL is omitted.
out=$(run_launcher "$FIXTURES/whitespace.json")
assert_line "whitespace base_url" "$out" "BASE_URL=__UNSET__"

# Shell metacharacters stay literal and nothing executes; string "true" is not
# accepted as a JSON boolean for trust_proxy.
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

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
