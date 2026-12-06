# Tasks

## 1. App Backup Configuration

- [x] 1.1 Add `backup: cold` to `itemized/config.yaml` (keeping `watchdog` omitted in favor of the inherited Docker `HEALTHCHECK` on `/up`) and verify `itemized/config.yaml` remains valid YAML conforming to Home Assistant App manifest conventions.

## 2. Repository and In-App Documentation

- [x] 2.1 Update `README.md` to add the 1-click HACS repository badge (`https://my.home-assistant.io/redirect/hacs_repository/?owner=itemizedapp&repository=itemized-hass&category=integration`) ahead of the `config_flow_start` badge and update the pairing section to describe HACS installation, automatic local-App detection, browser pairing, and the manual token fallback; verify all My Home Assistant redirect URLs and markdown links are well-formed.
- [x] 2.2 Update `itemized/DOCS.md` so the **Pair with the Itemized integration** section documents HACS installation, automatic local-App detection, one-click browser pairing, and manual `<slug-with-dashes>:8080` + API token fallback; verify `itemized/DOCS.md` accurately matches the App options and `itemized-hass` setup flow.

## 3. Verification

- [x] 3.1 Run repository checks (`shellcheck`, `hadolint itemized/Dockerfile`, and `tests/run-launcher-tests.sh`) and confirm all checks pass.
