#!/bin/sh
# Updates the App version, pinned upstream build sources, and changelog for a
# release. Run from the release workflow after the wrapper image is published.
set -eu

usage() {
    printf 'Usage: %s <X.Y.Z> [YYYY-MM-DD]\n' "$0" >&2
}

die() {
    printf 'update-release-metadata: %s\n' "$*" >&2
    exit 1
}

VERSION="${1:-}"
DATE="${2:-$(date -u +%Y-%m-%d)}"

[ -n "$VERSION" ] || {
    usage
    exit 2
}

printf '%s' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' \
    || die "version must be stable SemVer (X.Y.Z), got '$VERSION'"
printf '%s' "$DATE" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' \
    || die "date must be YYYY-MM-DD, got '$DATE'"

ROOT="${REPO_ROOT:-$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)}"
CONFIG="$ROOT/itemized/config.yaml"
BUILD="$ROOT/itemized/build.yaml"
DOCKERFILE="$ROOT/itemized/Dockerfile"
CHANGELOG="$ROOT/itemized/CHANGELOG.md"

for file in "$CONFIG" "$BUILD" "$DOCKERFILE" "$CHANGELOG"; do
    [ -f "$file" ] || die "missing $file"
done

TMP="$(mktemp -d "${TMPDIR:-/tmp}/itemized-release.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT INT TERM

[ "$(grep -c '^version:' "$CONFIG")" -eq 1 ] \
    || die "expected exactly one version line in $CONFIG"
sed "s|^version:.*|version: \"$VERSION\"|" "$CONFIG" >"$TMP/config.yaml"
mv "$TMP/config.yaml" "$CONFIG"

sed -E \
    "s#^([[:space:]]*(amd64|aarch64):[[:space:]]*ghcr\.io/itemizedapp/itemized:)[^[:space:]]+#\1$VERSION#" \
    "$BUILD" >"$TMP/build.yaml"
mv "$TMP/build.yaml" "$BUILD"

for arch in amd64 aarch64; do
    grep -Eq "^[[:space:]]*${arch}:[[:space:]]*ghcr\.io/itemizedapp/itemized:${VERSION}[[:space:]]*$" "$BUILD" \
        || die "failed to update $arch build source in $BUILD"
done

[ "$(grep -Ec '^ARG BUILD_FROM=ghcr\.io/itemizedapp/itemized:[^[:space:]]+$' "$DOCKERFILE")" -eq 1 ] \
    || die "expected exactly one BUILD_FROM line in $DOCKERFILE"
sed -E \
    "s#^(ARG BUILD_FROM=ghcr\.io/itemizedapp/itemized:)[^[:space:]]+\$#\1$VERSION#" \
    "$DOCKERFILE" >"$TMP/Dockerfile"
mv "$TMP/Dockerfile" "$DOCKERFILE"
grep -Eq "^ARG BUILD_FROM=ghcr\.io/itemizedapp/itemized:${VERSION}\$" "$DOCKERFILE" \
    || die "failed to update BUILD_FROM in $DOCKERFILE"

if [ -n "${UPSTREAM_NOTES_FILE:-}" ]; then
    [ -f "$UPSTREAM_NOTES_FILE" ] || die "upstream notes file not found: $UPSTREAM_NOTES_FILE"
    tr -d '\r' <"$UPSTREAM_NOTES_FILE" >"$TMP/upstream-notes.md"

    awk '
        BEGIN { n = 0 }
        /^#{1,6}[[:space:]]/ { exit }
        { lines[++n] = $0 }
        END {
            start = 1
            while (start <= n && lines[start] ~ /^[[:space:]]*$/) start++
            end = n
            while (end >= start && lines[end] ~ /^[[:space:]]*$/) end--
            for (i = start; i <= end; i++) print lines[i]
        }
    ' "$TMP/upstream-notes.md" >"$TMP/summary.md"

    awk '
        BEGIN { in_sec = 0; n = 0 }
        /^#{1,6}[[:space:]]/ {
            if (in_sec) exit
            if (tolower($0) ~ /^###[[:space:]]+upgrade[[:space:]]+notes[[:space:]]*$/) {
                in_sec = 1
            }
            next
        }
        in_sec { lines[++n] = $0 }
        END {
            start = 1
            while (start <= n && lines[start] ~ /^[[:space:]]*$/) start++
            end = n
            while (end >= start && lines[end] ~ /^[[:space:]]*$/) end--
            for (i = start; i <= end; i++) print lines[i]
        }
    ' "$TMP/upstream-notes.md" >"$TMP/upgrade-notes.md"
fi

if grep -Fq "## [$VERSION]" "$CHANGELOG"; then
    printf 'Changelog already contains %s; leaving it unchanged\n' "$VERSION"
else
    if [ -f "$TMP/summary.md" ] && grep -q '[^[:space:]]' "$TMP/summary.md"; then
        {
            printf '## [%s] - %s\n\n' "$VERSION" "$DATE"
            cat "$TMP/summary.md"
            if [ -f "$TMP/upgrade-notes.md" ] && grep -q '[^[:space:]]' "$TMP/upgrade-notes.md"; then
                printf '\n### Upgrade notes\n\n'
                cat "$TMP/upgrade-notes.md"
            fi
            printf '\n### Upstream\n\n'
            printf -- '- Packages itemized [%s](https://github.com/itemizedapp/itemized/releases/tag/v%s).\n' "$VERSION" "$VERSION"
        } >"$TMP/entry.md"
    else
        entry="## [$VERSION] - $DATE

Wrapper image rebuilt against itemized $VERSION.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v$VERSION"
        printf '%s\n' "$entry" >"$TMP/entry.md"
    fi
    awk -v entry_file="$TMP/entry.md" '
        BEGIN {
            while ((getline line < entry_file) > 0) {
                entry = entry line "\n"
            }
            close(entry_file)
        }
        /^## \[/ && !inserted {
            printf "%s\n", entry
            inserted = 1
        }
        { print }
        END {
            if (!inserted) {
                printf "\n%s\n", entry
            }
        }
    ' "$CHANGELOG" >"$TMP/CHANGELOG.md"
    mv "$TMP/CHANGELOG.md" "$CHANGELOG"
fi

printf 'Updated release metadata to %s (%s)\n' "$VERSION" "$DATE"
