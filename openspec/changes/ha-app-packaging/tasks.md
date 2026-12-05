# Tasks

## 1. Repository scaffold and branding

- [x] 1.1 Add `LICENSE` with the MIT text and `Copyright (c) 2026 itemized contributors`, then verify the file exists and contains the standard MIT permission grant.
- [x] 1.2 Add `repository.yaml` with `name: Itemized`, `url: https://github.com/itemizedapp/itemized-ha-app`, and `maintainer: Christopher Hagerman <chris.hagerman@me.com>`, then verify it parses with `python3 -c 'import yaml,sys; yaml.safe_load(open("repository.yaml"))'`.
- [x] 1.3 Write `README.md` covering the one-click badge, adding the repository, installing the App, opening it from the sidebar, setting `base_url` for QR labels, the optional direct port, and pairing with `itemized-hass`, then verify the badge URL is exactly `https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fitemizedapp%2Fitemized-ha-app`.
- [x] 1.4 Add `itemized/icon.png` at 256x256 and `itemized/logo.png` derived from `../itemized/web/public/icon-maskable-512.png`, then verify dimensions with `sips -g pixelWidth -g pixelHeight itemized/icon.png` (or `file`) and confirm both are PNG files.

## 2. Home Assistant App definition

- [x] 2.1 Add `itemized/config.yaml` with `name: Itemized`, `slug: itemized`, `version: 1.6.0`, `arch: [amd64, aarch64]`, `image: ghcr.io/itemizedapp/itemized-ha-app`, and `init: false`, omitting `startup`/`boot` so Home Assistant defaults apply, then verify the YAML parses and `version` matches the current upstream tag `v1.6.0`.
- [x] 2.2 Add the Ingress and access fields (`ingress: true`, `ingress_port: 8080`, `panel_icon: mdi:package-variant-closed`, `panel_title: Itemized`, `panel_admin: false`, `ports: {"8080/tcp": null}`, and `ports_description`), rely on the inherited Docker `HEALTHCHECK` instead of the deprecated `watchdog` option, then verify the add-on linter accepts the definition and the port is null by default.
- [x] 2.3 Add minimal `options` (`base_url: ""`, `trust_proxy: false`) and matching `schema` (`base_url: url?`, `trust_proxy: bool`), then verify no itemized UI-editable settings are duplicated and the schema key set exactly matches the option key set.
- [x] 2.4 Add `itemized/translations/en.yaml` with labels and descriptions for `base_url` and `trust_proxy`, then verify every translation key exists in the App schema and the linter passes.
- [x] 2.5 Add `itemized/build.yaml` mapping `amd64` and `aarch64` to `ghcr.io/itemizedapp/itemized:1.6.0`, then verify both entries parse and both reference the App's declared version.
- [x] 2.6 Write `itemized/DOCS.md` covering first-run local login, re-login after an Ingress token rotation, `base_url` plus optional port for printed QR labels, and pointing `itemized-hass` at the App, then verify each topic has a heading and the documented base URL is never an ingress URL.
- [x] 2.7 Create `itemized/CHANGELOG.md` with a Keep a Changelog header and a `1.6.0` entry that identifies the upstream release, then verify the newest version heading matches `config.yaml`.

## 3. Wrapper image and launcher

- [x] 3.1 Add `itemized/Dockerfile` as a thin wrapper (`ARG BUILD_FROM` with default `ghcr.io/itemizedapp/itemized:1.6.0`, `FROM ${BUILD_FROM}`, install `jq`, copy `rootfs`, replace the upstream entrypoint with `/usr/local/bin/run.sh`), then verify `hadolint itemized/Dockerfile` passes and a local `docker build` succeeds.
- [x] 3.2 Implement `itemized/rootfs/usr/local/bin/run.sh` to default `PORT=8080`, `DB_PATH=/data/itemized.db`, and `TRUST_INGRESS_HEADER=true`; trim and export non-empty `BASE_URL`; export only JSON-true `TRUST_PROXY=true`; reject control characters; treat a missing options file as defaults and invalid JSON as a logged failure; and `exec` `${ITEMIZED_EXEC:-/usr/local/bin/docker-entrypoint.sh}`, then verify `shellcheck itemized/rootfs/usr/local/bin/run.sh` is clean.
- [x] 3.3 Add `tests/run-launcher-tests.sh` plus fixtures and an environment-dumping exec stub covering empty/`{}` options, populated `base_url` plus `trust_proxy: true`, null/whitespace `base_url`, shell metacharacters, control characters, missing options, and invalid JSON, then verify the script exits zero and prints one pass line per case.
- [x] 3.4 Add `tests/smoke.sh` that builds the image, mounts a temporary `/data` with a sample `options.json`, waits for `/up`, asserts `GET /` contains `<meta name="itemized-base-path" content="/api/hassio_ingress/testtoken">` when sent `X-Ingress-Path`, asserts `/data/itemized.db` exists after stopping the container, and cleans up, then verify the script runs successfully on local `linux/amd64`.
- [x] 3.5 Run the launcher tests and smoke test together and confirm the defaults, ingress meta tag, and persistent database checks all pass before wiring CI.

## 4. Lint CI

- [x] 4.1 Add `.github/workflows/lint.yaml` triggered on `push` and `pull_request` that validates `repository.yaml`, `itemized/config.yaml`, `itemized/build.yaml`, and `itemized/translations/en.yaml` as YAML, runs ShellCheck on the launcher and test scripts, runs Hadolint on the Dockerfile, runs `tests/run-launcher-tests.sh`, and runs `frenck/action-addon-linter@v2` against `./itemized`, then verify the workflow file parses with `actionlint` or a YAML parser and run each command locally.
- [x] 4.2 Confirm the lint workflow fails on a deliberately broken fixture (invalid YAML, ShellCheck error, and linter violation) and revert the fixture, then verify a normal run is green on a pull request.

## 5. Release automation

- [x] 5.1 Add `scripts/update-release-metadata.sh` that sets `itemized/config.yaml` `version`, rewrites both `itemized/build.yaml` base image tags, and prepends a dated `## [<version>]` entry to `itemized/CHANGELOG.md`, then verify it against a temporary copy for `1.6.0` and `1.6.1` and confirm only the intended lines change.
- [x] 5.2 Add version validation and upstream image verification to `.github/workflows/release.yaml` (`repository_dispatch` type `itemized-release` with `client_payload.version` and `workflow_dispatch` with a `version` input), rejecting non-`X.Y.Z` values and missing `ghcr.io/itemizedapp/itemized:<version>` images, then verify the job fails for an invalid version and a nonexistent version without touching files.
- [x] 5.3 Configure the release workflow to build and push `ghcr.io/itemizedapp/itemized-ha-app:<version>` and `:latest` for `linux/amd64` and `linux/arm64` before the metadata step, with a single-arch smoke build first and `io.hass.*`/OCI labels, then verify the workflow ordering in the YAML and confirm the first real run publishes both manifests.
- [x] 5.4 Add the metadata commit and pull-request step using `RELEASE_PR_TOKEN` (contents and pull-requests write) with the deterministic branch `release/v<version>`, then verify a `workflow_dispatch` or `repository_dispatch` run opens or updates exactly one release PR and does not commit directly to `main`.
- [x] 5.5 Document in `README.md` the exact `itemized` release step using `repository_dispatch` with event type `itemized-release`, the target repository, the `client_payload.version`, and the required fine-grained token scope, then verify the snippet matches the workflow trigger and can be copied as-is.
- [x] 5.6 Document the release prerequisites (`RELEASE_PR_TOKEN`, `packages: write`, public GHCR package, stable SemVer only), then verify each referenced secret or setting appears in the workflow and README checklist.

## 6. First release and install verification

- [x] 6.1 Push the repository and confirm the lint workflow is green on the initial pull request.
- [x] 6.2 Run the release workflow manually for `1.6.0` before announcing the repository, then verify `docker buildx imagetools inspect ghcr.io/itemizedapp/itemized-ha-app:1.6.0` reports both `linux/amd64` and `linux/arm64` and `:latest` points at the same release.
- [x] 6.3 Set the `itemized-ha-app` GHCR package visibility to public, then verify an unauthenticated `docker pull ghcr.io/itemizedapp/itemized-ha-app:1.6.0` succeeds.
- [x] 6.4 Merge the release pull request, add the repository to a Home Assistant OS instance, install Itemized, and verify the initial `1.6.0` local-auth install: the sidebar panel opens through Ingress, itemized login is required, `/up` is healthy, and the database survives an App restart.
- [x] 6.5 Configure the upstream `itemized` secret and dispatch step, trigger a test release dispatch, and verify `itemized-ha-app` starts a release run with the expected version.

## 7. Home Assistant authentication mode

- [x] 7.1 Add `auth_mode: list(home_assistant|local)` with default `home_assistant` to `itemized/config.yaml` and matching labels/descriptions to `itemized/translations/en.yaml`; reword `base_url` as an advanced optional override; keep `trust_proxy` for local mode and document that HA mode forces it. Verify the add-on linter accepts the schema and the translation keys exactly match the option keys.
- [x] 7.2 Update `itemized/rootfs/usr/local/bin/run.sh` to parse and export `AUTH_MODE`, force `TRUST_PROXY=true` in `home_assistant` mode, export `BASE_URL` only for a non-empty advanced `base_url`, discover `HA_APP_SLUG` through `SUPERVISOR_SOCKET` with the `http://supervisor`/`SUPERVISOR_TOKEN` fallback, add a `CURL` test seam, log and continue on lookup failure, and reject an invalid `auth_mode`. Verify `shellcheck` is clean.
- [x] 7.3 Add `curl` to `itemized/Dockerfile` for the Supervisor socket lookup, keep the hadolint suppression, and verify `hadolint itemized/Dockerfile` plus a local build.
- [x] 7.4 Extend `tests/run-launcher-tests.sh` and fixtures for the default HA mode, local mode, advanced `base_url`, forced `TRUST_PROXY`, slug-discovery success/failure via a `CURL` stub, and invalid `auth_mode`; verify every case passes.
- [x] 7.5 Extend `tests/smoke.sh` to keep the local-mode `/up` and Ingress-prefix checks and add a Home Assistant mode path: trusted test peer with `HA_TRUSTED_PROXIES`, header authentication, and a slug-derived `/app/<slug>` label URL; verify on `linux/amd64` and the local architecture.
- [x] 7.6 Update `README.md`, `itemized/DOCS.md`, and translations for the default Home Assistant sign-in, the first-admin bootstrap, switching to `local`, the advanced `base_url`/canonical-URL guidance, the internal `<slug-with-dashes>:8080` API URL, and the optional-port behavior in each auth mode. Include the upgrade note that existing installs move to HA mode while keeping `/data`.
- [x] 7.7 Run the full local lint stack (`actionlint`, YAML parse, ShellCheck, Hadolint, launcher tests, smoke tests, add-on linter) and confirm the workflows remain green.
- [ ] 7.8 Ship both projects together: once the upstream `itemized` release containing `AUTH_MODE`/`HA_APP_SLUG` exists, run the release workflow, verify both architecture manifests, the `latest` tag, and the metadata PR, ensure the generated changelog entry calls out the new `auth_mode: home_assistant` default, then update the HA install and confirm no itemized login is required and printed labels deep-link through `/app/<slug>`.
- [ ] 7.9 Remove the empty `base_url` default from `itemized/config.yaml` so Supervisor's `url?` validation accepts a fresh install, keep the option optional in the schema and UI, and verify the add-on linter plus a clean start with no `base_url` key.

## Workflow follow-up

- Archive the change after the first release, Home Assistant install verification, and the Home Assistant auth-mode release verification are complete.
