#!/bin/sh
# Exercises scripts/update-release-metadata.sh against isolated copies of the
# App metadata files without touching the repository working tree.
set -eu

ROOT=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
SCRIPT="$ROOT/scripts/update-release-metadata.sh"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/itemized-metadata.XXXXXX")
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

setup_repo() {
    case_dir="$TMP/$1"
    mkdir -p "$case_dir/itemized"
    cat >"$case_dir/itemized/config.yaml" <<'EOF'
name: Itemized
version: "1.11.0"
slug: itemized
EOF
    cat >"$case_dir/itemized/build.yaml" <<'EOF'
build_from:
  amd64: ghcr.io/itemizedapp/itemized:1.11.0
  aarch64: ghcr.io/itemizedapp/itemized:1.11.0
EOF
    cat >"$case_dir/itemized/Dockerfile" <<'EOF'
ARG BUILD_FROM=ghcr.io/itemizedapp/itemized:1.11.0
# hadolint ignore=DL3006
FROM ${BUILD_FROM}
EOF
    cat >"$case_dir/itemized/CHANGELOG.md" <<'EOF'
# Changelog

All notable changes are documented here.

## [1.11.0] - 2026-12-12

Wrapper image rebuilt against itemized 1.11.0.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.11.0
EOF
    printf '%s\n' "$case_dir"
}

assert_contains() {
    ac_name=$1
    ac_file=$2
    ac_needle=$3
    if grep -Fq -- "$ac_needle" "$ac_file"; then
        pass "$ac_name: contains '$ac_needle'"
    else
        fail "$ac_name: expected '$ac_needle' in $ac_file"
    fi
}

assert_not_contains() {
    anc_name=$1
    anc_file=$2
    anc_needle=$3
    if grep -Fq -- "$anc_needle" "$anc_file"; then
        fail "$anc_name: unexpected '$anc_needle' in $anc_file"
    else
        pass "$anc_name: omits '$anc_needle'"
    fi
}

assert_metadata_updated() {
    amu_name=$1
    amu_dir=$2
    amu_version=$3
    assert_contains "$amu_name config" "$amu_dir/itemized/config.yaml" "version: \"$amu_version\""
    assert_contains "$amu_name build amd64" "$amu_dir/itemized/build.yaml" "amd64: ghcr.io/itemizedapp/itemized:$amu_version"
    assert_contains "$amu_name build aarch64" "$amu_dir/itemized/build.yaml" "aarch64: ghcr.io/itemizedapp/itemized:$amu_version"
    assert_contains "$amu_name dockerfile" "$amu_dir/itemized/Dockerfile" "ARG BUILD_FROM=ghcr.io/itemizedapp/itemized:$amu_version"
}

# 1. Fallback mode (no UPSTREAM_NOTES_FILE).
repo=$(setup_repo "fallback")
REPO_ROOT="$repo" "$SCRIPT" 1.12.0 2026-12-13 >/dev/null
assert_metadata_updated "fallback" "$repo" "1.12.0"
assert_contains "fallback heading" "$repo/itemized/CHANGELOG.md" "## [1.12.0] - 2026-12-13"
assert_contains "fallback body" "$repo/itemized/CHANGELOG.md" "Wrapper image rebuilt against itemized 1.12.0."
assert_contains "fallback preserves prior" "$repo/itemized/CHANGELOG.md" "## [1.11.0] - 2026-12-12"

# 2. Enriched mode with CRLF, summary, Upgrade notes, and Added.
repo=$(setup_repo "enriched")
notes_crlf="$TMP/notes-crlf.md"
printf '1.12.0 speeds up barcode scanning.\r\n\r\n### Upgrade notes\r\n\r\n- Adds migration 018.\r\n\r\n### Added\r\n\r\n- Faster scanning.\r\n' >"$notes_crlf"
REPO_ROOT="$repo" UPSTREAM_NOTES_FILE="$notes_crlf" "$SCRIPT" 1.12.0 2026-12-13 >/dev/null
assert_metadata_updated "enriched" "$repo" "1.12.0"
assert_contains "enriched heading" "$repo/itemized/CHANGELOG.md" "## [1.12.0] - 2026-12-13"
assert_contains "enriched summary" "$repo/itemized/CHANGELOG.md" "1.12.0 speeds up barcode scanning."
assert_contains "enriched upgrade heading" "$repo/itemized/CHANGELOG.md" "### Upgrade notes"
assert_contains "enriched upgrade body" "$repo/itemized/CHANGELOG.md" "- Adds migration 018."
assert_contains "enriched upstream link" "$repo/itemized/CHANGELOG.md" "- Packages itemized [1.12.0](https://github.com/itemizedapp/itemized/releases/tag/v1.12.0)."
assert_not_contains "enriched excludes Added" "$repo/itemized/CHANGELOG.md" "### Added"
assert_not_contains "enriched excludes Added bullet" "$repo/itemized/CHANGELOG.md" "- Faster scanning."
if LC_ALL=C grep -q "$(printf '\r')" "$repo/itemized/CHANGELOG.md"; then
    fail "enriched: CR character remained in CHANGELOG.md"
else
    pass "enriched: no CR characters"
fi
assert_contains "enriched preserves prior" "$repo/itemized/CHANGELOG.md" "## [1.11.0] - 2026-12-12"

# 3. Summary-only mode (no Upgrade notes section).
repo=$(setup_repo "summary-only")
notes_summary="$TMP/notes-summary.md"
cat >"$notes_summary" <<'EOF'

1.12.1 fixes QR label scaling on mobile.

### Fixed

- Fixed QR label width.
EOF
REPO_ROOT="$repo" UPSTREAM_NOTES_FILE="$notes_summary" "$SCRIPT" 1.12.1 2026-12-14 >/dev/null
assert_metadata_updated "summary-only" "$repo" "1.12.1"
assert_contains "summary-only body" "$repo/itemized/CHANGELOG.md" "1.12.1 fixes QR label scaling on mobile."
assert_contains "summary-only upstream" "$repo/itemized/CHANGELOG.md" "### Upstream"
assert_not_contains "summary-only omits Upgrade notes" "$repo/itemized/CHANGELOG.md" "### Upgrade notes"
assert_not_contains "summary-only excludes Fixed" "$repo/itemized/CHANGELOG.md" "### Fixed"

# 4. Empty or heading-only notes file falls back cleanly.
repo=$(setup_repo "heading-only")
notes_heading="$TMP/notes-heading.md"
cat >"$notes_heading" <<'EOF'
### Added

- Something without an intro summary.
EOF
REPO_ROOT="$repo" UPSTREAM_NOTES_FILE="$notes_heading" "$SCRIPT" 1.12.2 2026-12-15 >/dev/null
assert_contains "heading-only fallback" "$repo/itemized/CHANGELOG.md" "Wrapper image rebuilt against itemized 1.12.2."

# 5. Idempotency: existing version leaves CHANGELOG.md unchanged while updating metadata.
repo=$(setup_repo "idempotent")
cp "$repo/itemized/CHANGELOG.md" "$TMP/changelog-before.md"
printf '1.11.0' >/dev/null
sed 's/1\.11\.0/1.10.0/' "$repo/itemized/config.yaml" >"$TMP/cfg" && mv "$TMP/cfg" "$repo/itemized/config.yaml"
sed 's/1\.11\.0/1.10.0/g' "$repo/itemized/build.yaml" >"$TMP/bld" && mv "$TMP/bld" "$repo/itemized/build.yaml"
sed 's/1\.11\.0/1.10.0/' "$repo/itemized/Dockerfile" >"$TMP/dkr" && mv "$TMP/dkr" "$repo/itemized/Dockerfile"
REPO_ROOT="$repo" UPSTREAM_NOTES_FILE="$notes_summary" "$SCRIPT" 1.11.0 2026-12-12 >/dev/null
assert_metadata_updated "idempotent" "$repo" "1.11.0"
if cmp -s "$TMP/changelog-before.md" "$repo/itemized/CHANGELOG.md"; then
    pass "idempotent: existing changelog left unchanged"
else
    fail "idempotent: existing changelog was modified"
fi

# 6. Error cases.
repo=$(setup_repo "errors")
if REPO_ROOT="$repo" "$SCRIPT" 1.2.0-rc.1 2026-12-15 >/dev/null 2>&1; then
    fail "invalid semver: script exited zero"
else
    pass "invalid semver rejected"
fi

if REPO_ROOT="$repo" UPSTREAM_NOTES_FILE="$TMP/missing-notes.md" "$SCRIPT" 1.12.0 2026-12-15 >/dev/null 2>&1; then
    fail "missing notes file: script exited zero"
else
    pass "missing notes file rejected"
fi

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
