# Itemized Home Assistant App

[![Open your Home Assistant instance and show the App repository.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fitemizedapp%2Fitemized-ha-app)
[![Open your Home Assistant instance and open the Itemized integration repository inside HACS.](https://my.home-assistant.io/badges/hacs_repository.svg)](https://my.home-assistant.io/redirect/hacs_repository/?owner=itemizedapp&repository=itemized-hass&category=integration)
[![Open your Home Assistant instance and start setting up the Itemized integration.](https://my.home-assistant.io/badges/config_flow_start.svg)](https://my.home-assistant.io/redirect/config_flow_start/?domain=itemized)

A first-party Home Assistant App (add-on) that packages [itemized](https://github.com/itemizedapp/itemized), the self-hosted household inventory and expiration tracker, for one-click installation on Home Assistant OS.

The App runs the published multi-arch itemized server image, opens in the Home Assistant sidebar through Ingress, keeps its SQLite database in `/data`, and signs users in with their existing Home Assistant user by default. It does not fork the backend. A `local` auth mode remains available for direct-port, non-Home-Assistant, or troubleshooting use.

## What you get

- Itemized in the Home Assistant sidebar through Ingress, with no port forwarding required.
- Sign-in through your existing Home Assistant user, with no separate itemized setup by default.
- The same upstream itemized server, web UI, API, and `/up` health endpoint.
- Persistent SQLite storage in `/data`, included in Home Assistant backups.
- QR labels that open the matching item through the stable Home Assistant app-panel URL.
- An optional published port for LAN API clients and non-Home-Assistant use.
- Automatic wrapper image updates when upstream itemized publishes a new release.

## Install

### One-click

Click the badge above, or open this URL in a browser on your Home Assistant network:

```text
https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fitemizedapp%2Fitemized-ha-app
```

Then install **Itemized** from the App store and start it.

### Manual

1. In Home Assistant, open **Settings -> Add-ons -> Add-on Store**.
2. Open the three-dot menu, choose **Repositories**, and add `https://github.com/itemizedapp/itemized-ha-app`.
3. Install **Itemized**.
4. Start the App and open it from the sidebar.

## First run

Open **Itemized** from the sidebar. With the default `auth_mode: home_assistant`, Home Assistant signs you in automatically and there is no itemized setup screen. The first Home Assistant administrator to open the App becomes the itemized administrator; other Home Assistant users are provisioned as members, and roles/display names stay in sync.

To use a separate itemized account instead, set `auth_mode: local` and restart the App. The first visit then shows itemized's own setup/login screen.

All other itemized settings, including OIDC (local mode only), AI classification, and API tokens, live in itemized's **Settings** area, not in the App Configuration tab.

### Upgrading from 1.6.0

The first release with Home Assistant mode defaults to `auth_mode: home_assistant`, so existing installs switch from itemized login to Home Assistant sign-in on upgrade. The database in `/data` is preserved. Set `auth_mode: local` if you need the previous login behavior.

## Configuration

The App exposes only deployment-level options.

| Option | Default | Description |
| --- | --- | --- |
| `auth_mode` | `home_assistant` | `home_assistant` signs in with the Home Assistant user and skips itemized setup. `local` restores itemized's own login for direct-port, non-Home-Assistant, or troubleshooting use. |
| `base_url` | empty | Advanced override for printed QR labels. Leave empty to use the stable Home Assistant app-panel URL. Set a canonical LAN or HTTPS URL (for example a Nabu Casa URL) when labels printed from a LAN browser must resolve remotely. Never use an Ingress token URL. |
| `trust_proxy` | `false` | Local mode only. Enable when a reverse proxy sits in front of the optional published port. Home Assistant mode always trusts Supervisor's forwarded headers. |

### QR labels and the base URL override

Printed labels need a URL that survives restarts and Ingress token rotation. By default the App derives the stable Home Assistant app-panel URL:

```text
https://<your-ha>/app/<repo-id>_itemized/go/i/42
```

Home Assistant opens a fresh Ingress session for that URL, so no published port is required and label deep links open the matching item. The `<repo-id>_itemized` slug is assigned by Supervisor and can differ between installations.

Set the advanced `base_url` option only when you need a canonical URL:

- For labels printed from a LAN browser that must resolve remotely, set your Nabu Casa or HTTPS reverse-proxy URL.
- For direct LAN-only use in `local` mode, publish the optional port and use `http://homeassistant.local:8080` (or the host's LAN address).
- Do not use `https://<your-ha>/api/hassio_ingress/<token>`; the token changes and the label will stop working.

A non-empty `base_url` overrides itemized's own Base URL setting and makes that field read-only. Leave it empty to use the panel URL.

`X-Ingress-Path` handling stays enabled automatically, so the sidebar panel keeps working at whatever Ingress prefix Home Assistant assigns.

### Optional direct port

The App declares `8080/tcp` but leaves it unmapped by default. Ingress and the default Home Assistant label URLs do not need it.

In `home_assistant` mode, a published port is useful for Bearer-token API clients only: requests from non-Supervisor peers cannot supply trusted Home Assistant identity, so the UI over the direct port returns 403. Use the sidebar for the UI.

In `local` mode, a published port provides the direct itemized UI and is useful for LAN clients that do not use the Home Assistant app. Ingress remains available whether or not the port is published.

### Reverse proxy

In `local` mode, if a reverse proxy terminates TLS in front of the published port, set `trust_proxy: true`. Do not enable it when clients can reach the published port directly, because forwarded headers could then be spoofed.

Home Assistant mode always sets `TRUST_PROXY=true` so itemized can use HA Core's forwarded host and protocol for the app-panel URL. This does not weaken Home Assistant identity: auth headers are trusted only from the Supervisor peer.

The App does not bundle a reverse proxy or TLS termination.

## Pair with the Itemized integration

The separate [`itemized-hass`](https://github.com/itemizedapp/itemized-hass) custom integration adds sensors, a calendar, a two-way shopping list, and Assist actions. It talks to the itemized API, not to Home Assistant Ingress.

### 1. Install `itemized-hass` (HACS or manual)

- **HACS (recommended):** If you have HACS installed, click the HACS badge at the top of this README (or open `https://my.home-assistant.io/redirect/hacs_repository/?owner=itemizedapp&repository=itemized-hass&category=integration`), download **Itemized**, and restart Home Assistant.
- **Manual:** Follow the manual `custom_components/itemized` installation instructions in [`itemized-hass`](https://github.com/itemizedapp/itemized-hass) and restart Home Assistant.

### 2. Pair with automatic local-App detection and browser pairing (recommended)

1. In `home_assistant` mode, make sure a Home Assistant administrator has opened the **Itemized** App from the sidebar at least once so an itemized admin exists.
2. Click the **Add integration** badge at the top of this README (or go to **Settings -> Devices & services -> Add integration -> Itemized**).
3. `itemized-hass` automatically detects the running local Itemized App and offers a **Local Itemized App** option (no manual Docker hostname or published port required).
4. Select the local App and follow the one-click browser pairing link (opening `/app/<slug>/pair/<code>` in Itemized) to approve the connection—no manual API token copy is needed.

### Manual API-token fallback

For older servers, external servers, REST sensors, or if you prefer a manual token:

1. In itemized, open **Settings -> API Tokens** and create a personal token beginning with `itm_`. In Home Assistant mode, an administrator must have opened the App first so an itemized admin exists.
2. Enter **Server URL** using the App's internal Docker-network URL `http://<slug-with-dashes>:8080` (for example `http://727c692a-itemized:8080`), or a published LAN/HTTPS URL if the integration runs outside the Home Assistant network. Do not use a Home Assistant Ingress (`/api/hassio_ingress/...`) or panel (`/app/...`) URL.
3. Enter **Personal API Token** and keep **Verify SSL certificate** enabled unless you use a trusted self-signed certificate.

Leave `config_entry_id` empty when exactly one itemized server is configured.

## Data and backups

The database lives at `/data/itemized.db`. The App configures `backup: cold`, so Home Assistant briefly stops Itemized while archiving `/data` to capture a consistent SQLite WAL snapshot. You can also copy the file while the App is stopped.

Upstream itemized migrations run automatically on startup. Back up `/data/itemized.db` before downgrading, because migrations may not be reversible.

## Troubleshooting

- **I have to log in again after restarting or updating Home Assistant.** This applies to `local` mode: Ingress tokens rotate and itemized scopes its session cookie to the exact Ingress path. Home Assistant mode is stateless and does not have this problem.
- **The sidebar panel is missing.** Confirm the App is running and that your Home Assistant user can access it, then refresh Home Assistant. In Home Assistant mode there is no separate itemized login.
- **The direct port shows 403.** In `home_assistant` mode the UI must be opened from the sidebar; the published port only accepts Bearer API tokens. Switch to `local` if you need the direct UI.
- **Printed QR labels point somewhere wrong.** Leave `base_url` empty for the stable Home Assistant panel URL, or set a canonical LAN/HTTPS URL. Never use an Ingress token URL.
- **An upgrade changed how I sign in.** Releases with Home Assistant mode default to `auth_mode: home_assistant`; set `auth_mode: local` to restore itemized login. The database is preserved.
- **The App is unhealthy.** Check the App log. Docker's inherited health check uses the `/up` endpoint.

## Development

Build the wrapper locally (the base image is public):

```sh
docker build -t itemized-ha-app:dev itemized
```

Run the launcher and metadata script contract tests without Docker:

```sh
tests/run-launcher-tests.sh
tests/run-metadata-tests.sh
```

Run the Docker smoke test (Linux/amd64, free port `18080` by default):

```sh
tests/smoke.sh
```

The smoke test builds the wrapper, checks `/up` and the local-mode Ingress meta tag, then runs Home Assistant mode with a trusted test peer and asserts header authentication plus the slug-derived `https://<host>/app/<slug>` label URL. It also confirms that `/data/itemized.db` persists. Override `SMOKE_PORT`, `IMAGE`, or `PLATFORM` if needed.

To test Home Assistant mode before upstream publishes a release, build the local `itemized` checkout and point the wrapper at it:

```sh
docker build -t itemized:dev ../itemized
BUILD_FROM=itemized:dev tests/smoke.sh
```

Run the same checks CI runs:

```sh
shellcheck \
  itemized/rootfs/usr/local/bin/run.sh \
  scripts/update-release-metadata.sh \
  tests/run-launcher-tests.sh \
  tests/run-metadata-tests.sh \
  tests/exec-stub.sh \
  tests/curl-stub.sh \
  tests/curl-fail.sh \
  tests/smoke.sh
hadolint itemized/Dockerfile
tests/run-launcher-tests.sh
tests/run-metadata-tests.sh
```

## Releases

The release workflow publishes the multi-arch wrapper image before it changes the App version, so Home Assistant never advertises a version whose image is missing.

1. Validate the version (`X.Y.Z` only) and verify `ghcr.io/itemizedapp/itemized:<version>` exists.
2. Build and push `ghcr.io/itemizedapp/itemized-ha-app:<version>` and `:latest` for `linux/amd64` and `linux/arm64`.
3. Update `itemized/config.yaml`, `itemized/build.yaml`, `itemized/Dockerfile`, and `itemized/CHANGELOG.md` (pulling the upstream release summary and upgrade notes when available).
4. Open a pull request from `release/v<version>` for review.

### Trigger a release manually

```sh
gh workflow run release.yaml -f version=1.6.0
```

### Trigger from the upstream itemized release

Add a step like this to `itemized`'s release workflow after its image is published. It sends `repository_dispatch` with event type `itemized-release` and the version without the leading `v`.

```yaml
- name: Trigger Itemized Home Assistant App release
  env:
    GH_TOKEN: ${{ secrets.ITEMIZED_HA_APP_TOKEN }}
    VERSION: ${{ github.ref_name }}
  run: |
    gh api \
      --method POST \
      repos/itemizedapp/itemized-ha-app/dispatches \
      -f event_type=itemized-release \
      -f "client_payload[version]=${VERSION#v}"
```

`ITEMIZED_HA_APP_TOKEN` is a fine-grained personal access token stored in the `itemized` repository. It needs **Contents: Read and write** access to `itemizedapp/itemized-ha-app`; the dispatch endpoint requires contents write. The release workflow listens for `repository_dispatch` type `itemized-release` and reads `client_payload.version`.

### Release prerequisites

- `RELEASE_PR_TOKEN` in this repository: fine-grained PAT with **Contents: Read and write** and **Pull requests: Read and write** on `itemizedapp/itemized-ha-app`. A PR opened with the default `GITHUB_TOKEN` would not trigger the lint workflow, so the PAT is required.
- The workflow declares `packages: write` for the image push; leave it enabled.
- The `itemized-ha-app` GHCR package must be **public** so Home Assistant can pull it without credentials.
- Only stable `X.Y.Z` versions are accepted; `latest` tracks the newest stable wrapper.
- The default branch is `main`.

## License

MIT. See [LICENSE](LICENSE).
