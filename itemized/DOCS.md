# Itemized

Itemized is a self-hosted household inventory and expiration tracker. This App packages the published multi-arch itemized server image for Home Assistant OS, opens it in the sidebar through Ingress, and keeps its database in `/data`.

By default it signs you in with your existing Home Assistant user, so there is no separate itemized setup. Set `auth_mode: local` to use itemized's own login for direct-port, non-Home-Assistant, or troubleshooting use.

## First run

1. Open **Itemized** from the Home Assistant sidebar.
2. With the default `auth_mode: home_assistant`, Home Assistant signs you in automatically.
3. The first Home Assistant administrator to open the App becomes the itemized administrator. Other Home Assistant users are provisioned as members, and roles/display names stay in sync with Home Assistant.

To use a separate itemized account instead, set `auth_mode: local` and restart the App. The first visit then shows itemized's setup/login screen.

OIDC is available only in `local` mode. AI classification, API tokens, and other itemized settings remain in itemized's **Settings** area.

### Upgrading from 1.6.0

The first release with Home Assistant mode defaults to `auth_mode: home_assistant`, so existing installs switch from itemized login to Home Assistant sign-in on upgrade. The database in `/data` is preserved. Set `auth_mode: local` to restore the previous login behavior.

## Sign-in modes

- **`home_assistant` (default)** — itemized trusts Home Assistant identity headers only from the Supervisor peer. The sidebar works without an itemized password. The optional published port accepts Bearer API tokens from other clients but returns 403 for the UI.
- **`local`** — itemized requires its normal login. Use this for the direct-port UI, non-Home-Assistant clients, OIDC, or troubleshooting.

## Ingress and local-mode re-login

The App enables `TRUST_INGRESS_HEADER`, so itemized follows the per-request `X-Ingress-Path` prefix that Home Assistant assigns.

In `local` mode, itemized scopes its session cookie to that exact Ingress path. When Home Assistant rotates the Ingress token, for example after a restart or App update, you must log in again. Home Assistant mode is stateless and does not have this problem.

## QR labels

By default, printed labels encode the stable Home Assistant app-panel URL:

```text
https://<your-ha>/app/<repo-id>_itemized/go/i/42
```

Home Assistant opens a fresh Ingress session for that URL, follows the App panel route, and itemized opens the matching item. No published port is required. The `<repo-id>_itemized` slug is assigned by Supervisor and can differ between installations.

The advanced **Base URL override** (`base_url`) is for canonical URLs:

- Leave it empty to keep using the Home Assistant app-panel URL.
- Set a Nabu Casa or HTTPS reverse-proxy URL when labels printed from a LAN browser must resolve remotely.
- In `local` mode, you can publish the optional port and use `http://homeassistant.local:8080` or the host's LAN address.

A non-empty `base_url` overrides itemized's own Base URL setting and makes that field read-only. Never use a Home Assistant Ingress URL such as `https://<your-ha>/api/hassio_ingress/<token>`; the token changes and the label stops resolving.

### Optional direct port

The `8080/tcp` port is disabled by default and is not needed for Ingress or the default label URLs.

- In `home_assistant` mode, publish it only for Bearer-token API clients.
- In `local` mode, publish it for the direct itemized UI, LAN clients that do not use the Home Assistant app, or external API consumers.

Ingress works whether or not the port is published.

If a reverse proxy terminates TLS in front of the published port in `local` mode, enable **Trust reverse proxy**. Home Assistant mode always trusts Supervisor's forwarded headers.

## Pair with the Itemized integration

The separate [`itemized-hass`](https://github.com/itemizedapp/itemized-hass) integration adds sensors, a calendar, a two-way shopping list, and Assist actions. It talks to the itemized API, not to Ingress.

### 1. Install `itemized-hass`

- **HACS (recommended):** Open `https://my.home-assistant.io/redirect/hacs_repository/?owner=itemizedapp&repository=itemized-hass&category=integration` (or add `itemizedapp/itemized-hass` as a custom integration repository in HACS), download **Itemized**, and restart Home Assistant.
- **Manual:** Copy `custom_components/itemized` per the [`itemized-hass`](https://github.com/itemizedapp/itemized-hass) README and restart Home Assistant.

### 2. Automatic local-App detection and browser pairing (recommended)

1. In `home_assistant` mode, ensure a Home Assistant administrator has opened the **Itemized** App from the sidebar at least once so an itemized admin exists.
2. Open **Settings -> Devices & services -> Add integration** and choose **Itemized**.
3. `itemized-hass` automatically detects the running local Itemized App and offers a **Local Itemized App** option (no internal hostname or published port required).
4. Follow the one-click browser pairing link (opening `/app/<slug>/pair/<code>` in Itemized) to approve the connection and complete setup automatically.

### Manual setup fallback

For older servers, external servers, REST sensors, or manual configuration:

1. In itemized, open **Settings -> API Tokens** and create a personal token beginning with `itm_`. In Home Assistant mode, an administrator must have opened the App first so an itemized admin exists.
2. Use the App's internal Docker-network URL, for example `http://<slug-with-dashes>:8080` (such as `http://727c692a-itemized:8080`), or a published LAN/HTTPS URL if the integration runs outside the Home Assistant network. Do not use an Ingress (`/api/hassio_ingress/...`) or panel (`/app/...`) URL.
3. Add the **Itemized** integration with the server URL and personal API token.
4. Keep **Verify SSL certificate** enabled unless you use a trusted self-signed certificate.

## Data and backups

The SQLite database is stored at `/data/itemized.db`. Home Assistant includes App `/data` in its backups, and the App configures `backup: cold` so Home Assistant briefly stops Itemized while archiving `/data` to capture a clean SQLite WAL snapshot. You can also copy the file while the App is stopped.

Upstream itemized migrations run automatically on startup. Back up `/data/itemized.db` before downgrading, because migrations may not be reversible.

## Troubleshooting

- **The direct port shows 403**: in `home_assistant` mode use the sidebar for the UI; the port is for Bearer API tokens. Switch to `local` for direct UI access.
- **Logged out after a restart or update**: local mode rotated the Ingress token; log in again. Home Assistant mode is unaffected.
- **Panel missing**: confirm the App is running and your Home Assistant user can access it, then refresh.
- **QR labels resolve incorrectly**: leave `base_url` empty for the Home Assistant panel URL, or set a canonical LAN/HTTPS URL. Never use an Ingress token URL.
- **An upgrade changed how I sign in**: Home Assistant mode is the new default; set `auth_mode: local` to restore itemized login. Data is preserved.
- **App reported unhealthy**: check the App log. Docker's inherited health check uses `GET /up`.
