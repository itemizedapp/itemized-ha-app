# Itemized

Itemized is a self-hosted household inventory and expiration tracker. This App packages the published multi-arch itemized server image for Home Assistant OS, opens it in the sidebar through Ingress, and keeps its database in `/data`.

## First run

1. Open **Itemized** from the Home Assistant sidebar.
2. Complete itemized's own setup or login screen.
3. Create the household account.

Home Assistant credentials are not reused, Home Assistant administrators are not automatically itemized administrators, and no authentication bypass is enabled.

All other itemized settings, including OIDC, AI classification, and API tokens, are in itemized's **Settings** area rather than the App Configuration tab.

## Ingress and re-login

The App enables `TRUST_INGRESS_HEADER`, so itemized follows the per-request `X-Ingress-Path` prefix that Home Assistant assigns.

Itemized scopes its session cookie to that exact Ingress path. When Home Assistant rotates the Ingress token, for example after a restart or App update, the old cookie no longer applies and you must log in again. This is expected behavior.

## Durable QR labels

Set **Durable base URL** (`base_url`) to an address that will still work after Home Assistant restarts or rotates the Ingress token:

- LAN-only: publish the optional `8080/tcp` port and use `http://homeassistant.local:8080` or your host's LAN address.
- Remote: expose itemized through your own HTTPS reverse proxy and use that public URL.

Never use a Home Assistant Ingress URL such as `https://<your-ha>/api/hassio_ingress/<token>` as `base_url`. The token changes, and printed labels would stop resolving.

The optional port also enables direct LAN access, QR scanning from phones that do not use the Home Assistant app, and external API clients. It is disabled by default; Ingress works without it.

If a reverse proxy terminates TLS in front of the published port, enable **Trust reverse proxy** (`trust_proxy`). Leave it disabled when clients can reach the port directly.

## Pair with the Itemized integration

The separate [`itemized-hass`](https://github.com/itemizedapp/itemized-hass) integration adds sensors, a calendar, a two-way shopping list, and Assist actions. It talks to the itemized API, not to Ingress.

1. Enable the optional port and give the App a stable LAN address, or expose it through your own HTTPS reverse proxy.
2. In itemized, open **Settings -> API Tokens** and create a personal token beginning with `itm_`.
3. Add the **Itemized** integration in Home Assistant.
4. Enter the durable server URL, for example `http://homeassistant.local:8080`, and the personal API token.
5. Leave **Verify SSL certificate** enabled unless you use a trusted self-signed certificate.

## Data and backups

The SQLite database is stored at `/data/itemized.db`. Home Assistant includes App `/data` in its backups. You can also copy the file while the App is stopped.

Upstream itemized migrations run automatically on startup. Back up `/data/itemized.db` before downgrading, because migrations may not be reversible.

## Troubleshooting

- **Logged out after a restart or update**: the Ingress token rotated; log in again.
- **Panel missing**: confirm the App is running and refresh Home Assistant.
- **QR labels resolve incorrectly**: fix `base_url`; it must be a durable LAN or public URL, never an Ingress URL.
- **App reported unhealthy**: check the App log. Docker's inherited health check uses `GET /up`.
