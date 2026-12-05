# Itemized for Home Assistant

[![Open your Home Assistant instance and show the App repository.](https://my.home-assistant.io/badges/supervisor_add_addon_repository.svg)](https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fitemizedapp%2Fitemized-ha-app)
[![Open your Home Assistant instance and start setting up the Itemized integration.](https://my.home-assistant.io/badges/config_flow_start.svg)](https://my.home-assistant.io/redirect/config_flow_start/?domain=itemized)

A first-party Home Assistant App (add-on) that packages [itemized](https://github.com/itemizedapp/itemized), the self-hosted household inventory and expiration tracker, for one-click installation on Home Assistant OS.

The App runs the published multi-arch itemized server image, opens in the Home Assistant sidebar through Ingress, keeps its SQLite database in `/data`, and preserves itemized's normal local login. It does not fork the backend and does not bypass authentication.

## What you get

- Itemized in the Home Assistant sidebar through Ingress, with no port forwarding required.
- The same upstream itemized server, web UI, API, and `/up` health endpoint.
- Persistent SQLite storage in `/data`, included in Home Assistant backups.
- An optional published port for LAN clients, QR scanning, and external API consumers.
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

Open **Itemized** from the sidebar. The first visit presents itemized's own setup or login screen. Create the household account there; Home Assistant credentials are not reused, and Home Assistant administrators are not automatically itemized administrators.

All other itemized settings, including OIDC, AI classification, and API tokens, live in itemized's **Settings** area, not in the App Configuration tab.

## Configuration

The App exposes only deployment-level options.

| Option | Default | Description |
| --- | --- | --- |
| `base_url` | empty | Optional durable LAN or public URL used in printed QR labels, for example `http://homeassistant.local:8080` or `https://itemized.example.com`. Never use a Home Assistant Ingress URL. |
| `trust_proxy` | `false` | Enable only when a reverse proxy sits in front of the optional published port and you want itemized to trust its forwarded headers. |

### Durable base URL and QR labels

Printed labels encode a durable itemized URL. Set `base_url` to an address that will still work after Home Assistant restarts, renames the App, or rotates the Ingress token.

- For LAN-only use, publish the optional port and use `http://homeassistant.local:8080` (or your host's LAN address).
- For remote use, put itemized behind your own HTTPS reverse proxy and use that public URL.
- Do not use `https://<your-ha>/api/hassio_ingress/<token>`; the token changes and the QR label will stop working.

`X-Ingress-Path` handling stays enabled automatically, so the sidebar panel keeps working at whatever Ingress prefix Home Assistant assigns.

### Optional direct port

The App declares `8080/tcp` but leaves it unmapped by default. Map it in the App's network settings when you need:

- a stable LAN URL for QR labels,
- direct scanning from phones that do not use the Home Assistant app, or
- API access from the `itemized-hass` integration or other clients.

Ingress remains available whether or not the port is published.

### Reverse proxy

If a reverse proxy terminates TLS in front of the published port, set `trust_proxy: true`. Do not enable it when clients can reach the published port directly, because forwarded headers could then be spoofed.

The App does not bundle a reverse proxy or TLS termination.

## Pair with the Itemized integration

The separate [`itemized-hass`](https://github.com/itemizedapp/itemized-hass) custom integration adds sensors, a calendar, a two-way shopping list, and Assist actions. It talks to the itemized API, not to Home Assistant Ingress.

1. Enable the optional port and give the App a stable LAN address, or expose it through your own HTTPS reverse proxy.
2. In itemized, open **Settings -> API Tokens** and create a personal token beginning with `itm_`.
3. Install `itemized-hass` (HACS or manual) and add the **Itemized** integration with:
   - **Server URL**: the durable itemized URL, for example `http://homeassistant.local:8080`
   - **Personal API Token**: the token from step 2
   - **Verify SSL certificate**: keep enabled unless you use a trusted self-signed certificate
4. Leave `config_entry_id` empty when exactly one itemized server is configured.

The integration badge at the top of this README starts that flow.

## Data and backups

The database lives at `/data/itemized.db`. Home Assistant includes App `/data` in its backups, so a normal Home Assistant backup captures the itemized database. You can also copy the file while the App is stopped.

Upstream itemized migrations run automatically on startup. Back up `/data/itemized.db` before downgrading, because migrations may not be reversible.

## Troubleshooting

- **I have to log in again after restarting or updating Home Assistant.** Ingress tokens rotate and itemized scopes its session cookie to the exact Ingress path. A rotated token means a new cookie path, so log in again. This is expected.
- **The sidebar panel is missing.** Confirm the App is running, then refresh Home Assistant. The panel is available to non-administrators (`panel_admin: false`), but itemized login is still required.
- **Printed QR labels point somewhere wrong.** Correct `base_url`. It must be a durable LAN or public URL, never an Ingress URL.
- **The App is unhealthy.** Check the App log. Docker's inherited health check uses the `/up` endpoint.

## Development

Build the wrapper locally (the base image is public):

```sh
docker build -t itemized-ha-app:dev itemized
```

Run the launcher contract tests without Docker:

```sh
tests/run-launcher-tests.sh
```

Run the Docker smoke test (Linux/amd64, free port `18080` by default):

```sh
tests/smoke.sh
```

The smoke test builds the wrapper, checks `/up`, verifies that an `X-Ingress-Path` request renders the matching `itemized-base-path` meta tag, and confirms that `/data/itemized.db` persists in the mounted data directory. Override `SMOKE_PORT` or `IMAGE` if needed.

Run the same checks CI runs:

```sh
shellcheck itemized/rootfs/usr/local/bin/run.sh tests/run-launcher-tests.sh tests/exec-stub.sh tests/smoke.sh
hadolint itemized/Dockerfile
tests/run-launcher-tests.sh
```

## Releases

The release workflow publishes the multi-arch wrapper image before it changes the App version, so Home Assistant never advertises a version whose image is missing.

1. Validate the version (`X.Y.Z` only) and verify `ghcr.io/itemizedapp/itemized:<version>` exists.
2. Build and push `ghcr.io/itemizedapp/itemized-ha-app:<version>` and `:latest` for `linux/amd64` and `linux/arm64`.
3. Update `itemized/config.yaml`, `itemized/build.yaml`, and `itemized/CHANGELOG.md`.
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
