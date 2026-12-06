# Proposal

## Why

Upstream `itemized` runs SQLite in WAL mode (`journal_mode=WAL`), so Supervisor's default hot backup of `/data` risks capturing torn `-wal`/`-shm` state during active writes. In addition, the README's `config_flow_start` badge currently fails when `itemized-hass` is not installed yet, and both `README.md` and `itemized/DOCS.md` need to document the 1-click HACS installation, automatic local-App detection, and browser-pairing flow.

## What Changes

- Configure `backup: cold` in `itemized/config.yaml` so Home Assistant stops the App briefly during backups to guarantee consistent `/data/itemized.db` snapshots.
- Add a 1-click HACS repository redirect badge (`https://my.home-assistant.io/redirect/hacs_repository/?owner=itemizedapp&repository=itemized-hass&category=integration`) ahead of the `config_flow_start` badge in `README.md`.
- Update `README.md` and `itemized/DOCS.md` to document HACS installation of `itemized-hass`, automatic local-App discovery, one-click browser pairing, and the manual API-token + internal-URL fallback.

## Capabilities

### New Capabilities

_(None — all changes refine existing runtime and distribution contracts.)_

### Modified Capabilities

- `addon-runtime`: Require cold backups (`backup: cold`) so SQLite WAL databases in `/data` are backed up cleanly.
- `app-distribution`: Update repository and in-App documentation requirements to include the 1-click HACS install link before integration setup and cover automatic local-App discovery, browser pairing, and manual token fallback.

## Impact

- App manifest (`itemized/config.yaml`): adds `backup: cold` (while preserving the inherited Docker `HEALTHCHECK` and omitting deprecated `watchdog`).
- Documentation (`README.md`, `itemized/DOCS.md`): updated badges and integration pairing instructions.
- Launcher tests and CI (`tests/`, `.github/workflows/`): existing shellcheck, hadolint, and launcher checks continue to validate runtime behavior.
