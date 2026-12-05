# Proposal

## Why

`itemized` already supports multi-arch container images, `/up` health checks, and Home Assistant Ingress, but Home Assistant OS users must install and maintain it through generic Docker tooling. A first-party Home Assistant App repository packages the same server as a one-click, sidebar-integrated App without forking the backend, and automated release automation keeps each App version pinned to an upstream `itemized` release.

## What Changes

- Add Home Assistant App repository metadata (`repository.yaml`, MIT `LICENSE`, one-click install `README.md`).
- Add the `itemized` App definition with Ingress-only defaults: `config.yaml`, `build.yaml`, translations, docs, changelog, icon, and logo.
- Add a thin multi-arch wrapper image built from the published `itemized` runtime image. A launcher reads `/data/options.json`, exports `PORT`, `DB_PATH`, `TRUST_INGRESS_HEADER`, and optional `BASE_URL` / `TRUST_PROXY`, then hands off to the upstream entrypoint so `SIGTERM` still reaches `itemized` as PID 1.
- Keep the optional `8080/tcp` port disabled by default; Ingress is the primary access path and the port is only for LAN/QR/external API use.
- Add lint CI (YAML validation, ShellCheck, Hadolint, launcher tests, Home Assistant add-on linter) and a release workflow that builds/pushes the wrapper image before bumping `config.yaml`.
- Document the `repository_dispatch` call `itemized` should make so a new upstream release updates this App automatically.
- Add launcher unit tests plus a local Docker smoke test covering `/up`, the Ingress base-path meta tag, and persistent SQLite in `/data`.

## Capabilities

### New Capabilities

- `app-distribution`: Repository metadata, one-click installation, Home Assistant App definition (identity, version, architectures, Ingress panel, optional port, inherited health check, options schema), and user-facing documentation.
- `addon-runtime`: Wrapper image and launcher behavior: translating `/data/options.json` into the `itemized` environment contract, ingress-header trust, optional durable `base_url` and `trust_proxy`, persistent `/data` storage, clean signal handling, and the tests that verify that contract.
- `release-automation`: CI validation and the multi-arch wrapper release pipeline that verifies the upstream image, publishes the App image before a version bump, and keeps version/build/changelog metadata in sync with upstream releases.

### Modified Capabilities

None. This repository has no existing specs.

## Impact

- New files only; no changes to the `itemized` backend or the `itemized-hass` integration.
- New public container image `ghcr.io/itemizedapp/itemized-ha-app` for `linux/amd64` and `linux/arm64`.
- New GitHub Actions workflows and repository secrets/permissions: package write for the release image, and a token that allows `itemized`'s release workflow to send `repository_dispatch`.
- Home Assistant App users gain Ingress access, App updates, and persistent SQLite storage under `/data`; itemized's normal local login remains mandatory.
