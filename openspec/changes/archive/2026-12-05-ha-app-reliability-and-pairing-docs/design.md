# Design

## Context

See [proposal.md](./proposal.md) for motivation. Currently:
- `itemized/config.yaml` relies on Home Assistant Supervisor's default hot backup behavior, while `itemized` opens `/data/itemized.db` in SQLite `journal_mode=WAL`.
- `app-distribution/spec.md` explicitly requires relying on the upstream image's Docker `HEALTHCHECK` against `/up` and omitting Home Assistant's deprecated `watchdog` manifest option.
- `README.md` currently displays the `config_flow_start/?domain=itemized` badge directly after the App repository badge without a HACS installation step, causing a "Integration not found" error for users who have not installed `itemized-hass` yet.

## Goals / Non-Goals

**Goals:**
- Guarantee consistent SQLite WAL backups in `/data` with zero extra Supervisor permissions or backup scripts.
- Fix the broken first-click integration setup flow in `README.md` and keep `README.md` / `itemized/DOCS.md` aligned with HACS installation, automatic local-App detection, and browser pairing.

**Non-Goals:**
- Adding Home Assistant's deprecated `watchdog` option to `itemized/config.yaml` (intentionally omitted per `app-distribution` "Inherited health check" in favor of the upstream Docker `HEALTHCHECK` on `/up`).
- Bundling `custom_components/itemized` inside the App or adding `homeassistant_config:rw` permissions (deferred in favor of HACS Default distribution).
- Adding `hassio_api` or `homeassistant_api` permissions to `itemized/config.yaml`.

## Decisions

### 1. Use `backup: cold` in `itemized/config.yaml`
- **Choice**: Set `backup: cold` in `itemized/config.yaml`.
- **Rationale**: `itemized` is a small Go binary that exits cleanly on `SIGTERM` (guaranteed by `addon-runtime` "Clean process lifecycle" via `exec "$ITEMIZED_EXEC"`) and restarts in roughly one second. Cold backups flush/close SQLite cleanly before `/data` is archived without requiring custom `backup_pre`/`backup_post` scripts or SQLite CLI tools inside the wrapper image.
- **Alternatives considered**: Adding `sqlite3` + `backup_pre`/`backup_post` online backup scripts (`VACUUM INTO` / `.backup`) — rejected to keep the wrapper image minimal (`jq` and `curl` only) and avoid extra maintenance surface.

### 2. Preserve inherited Docker `HEALTHCHECK` (omit `watchdog`)
- **Choice**: Keep `watchdog` omitted from `itemized/config.yaml`.
- **Rationale**: Home Assistant Supervisor deprecated the `watchdog` add-on config option in favor of Docker `HEALTHCHECK`, and `app-distribution` explicitly prohibits declaring `watchdog`.

### 3. Badge ordering and updated pairing docs (`README.md`, `itemized/DOCS.md`)
- **Choice**: Order the My Home Assistant badges as:
  1. `supervisor_add_addon_repository` (install the App)
  2. `hacs_repository` (`owner=itemizedapp&repository=itemized-hass&category=integration`) (install the integration in HACS)
  3. `config_flow_start` (`domain=itemized`) (start integration pairing)
- **Rationale**: Users following the README top-to-bottom no longer hit a missing-integration error, and both `README.md` and `itemized/DOCS.md` describe the primary path (local-App auto-detect + browser pairing) while preserving the manual `<slug-with-dashes>:8080` + personal API token instructions for fallback/REST users.

## Risks / Trade-offs

- **[Brief downtime during scheduled backups]** -> `backup: cold` stops the App for the duration of the `/data` archive; since `itemized.db` is small and household inventory has no background telemetry ingestion, a few seconds of downtime during nightly backups is an acceptable trade-off for guaranteed database integrity.
- **[`hacs_repository` badge assumes HACS is installed]** -> Clearly label the badge for HACS users and retain manual `custom_components/itemized` installation instructions in `itemized-hass`.
