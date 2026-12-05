# Proposal

## Why

`itemized` already supports multi-arch container images, `/up` health checks, and Home Assistant Ingress, but Home Assistant OS users must install and maintain it through generic Docker tooling and then create a separate itemized account. A first-party Home Assistant App repository packages the same server as a one-click, sidebar-integrated App without forking the backend, uses Home Assistant's existing user identity by default, and keeps each App version pinned to an upstream `itemized` release through automated release automation.

## What Changes

- Add Home Assistant App repository metadata (`repository.yaml`, MIT `LICENSE`, one-click install `README.md`).
- Add the `itemized` App definition with Ingress-only defaults: `config.yaml`, `build.yaml`, translations, docs, changelog, icon, and logo.
- Add a thin multi-arch wrapper image built from the published `itemized` runtime image. A launcher reads `/data/options.json`, exports `PORT`, `DB_PATH`, `TRUST_INGRESS_HEADER`, the selected `AUTH_MODE`, and optional `BASE_URL` / `TRUST_PROXY`, discovers the App slug for the Home Assistant panel URL, then hands off to the upstream entrypoint so `SIGTERM` still reaches `itemized` as PID 1.
- Default the App to itemized's `home_assistant` auth mode: Home Assistant supplies the signed-in household user through Supervisor headers, itemized provisions and syncs those users, and local setup is skipped. Keep `local` as an opt-in mode for direct-port, non-HA, or troubleshooting use.
- Keep the optional `8080/tcp` port disabled by default; Ingress is the primary access path. In Home Assistant mode it serves Bearer-token API clients on the LAN, while QR labels use the stable HA app-panel URL by default.
- Add lint CI (YAML validation, ShellCheck, Hadolint, launcher tests, Home Assistant add-on linter) and a release workflow that builds/pushes the wrapper image before bumping `config.yaml`.
- Document the `repository_dispatch` call `itemized` should make so a new upstream release updates this App automatically.
- Add launcher unit tests plus local Docker smoke tests covering `/up`, the Ingress base-path meta tag, Home Assistant header authentication, slug-derived label URLs, and persistent SQLite in `/data`.

## Capabilities

### New Capabilities

- `app-distribution`: Repository metadata, one-click installation, Home Assistant App definition (identity, version, architectures, Ingress panel, optional port, inherited health check, auth and base-URL options), and user-facing documentation.
- `addon-runtime`: Wrapper image and launcher behavior: translating `/data/options.json` into the `itemized` environment contract, Home Assistant auth mode and slug discovery, ingress-header trust, optional durable `base_url` and `trust_proxy`, persistent `/data` storage, clean signal handling, and the tests that verify that contract.
- `release-automation`: CI validation and the multi-arch wrapper release pipeline that verifies the upstream image, publishes the App image before a version bump, and keeps version/build/changelog metadata in sync with upstream releases.

### Modified Capabilities

None. This repository has no existing specs.

## Impact

- New files only; no changes to the `itemized` backend or the `itemized-hass` integration.
- New public container image `ghcr.io/itemizedapp/itemized-ha-app` for `linux/amd64` and `linux/arm64`.
- New GitHub Actions workflows and repository secrets/permissions: package write for the release image, and a token that allows `itemized`'s release workflow to send `repository_dispatch`.
- Home Assistant App users gain Ingress access, App updates, persistent SQLite storage under `/data`, and sign-in through their existing Home Assistant user by default. `local` mode retains itemized's normal login for direct-port, non-HA, or troubleshooting use.
- No new Supervisor permissions are required: the wrapper reads its own slug through the App's existing Supervisor socket/API bypass and adds only `curl` to the image.
