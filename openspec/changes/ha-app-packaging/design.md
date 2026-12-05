# Design

## Context

See `proposal.md` for motivation and the three delta specs for required behavior.

Facts verified in the sibling `../itemized` checkout that shape the wrapper:

- Runtime image is `alpine:3.21` with `ca-certificates`, `tzdata`, and `su-exec`.
- Binary is `/usr/local/bin/itemized`; entrypoint is `/usr/local/bin/docker-entrypoint.sh`.
- The upstream entrypoint runs as root, creates and `chown`s the `DB_PATH` directory to `PUID:PGID` (default `1000:1000`), then `exec`s the binary with `su-exec`.
- Image defaults are `PORT=8080`, `DB_PATH=/data/itemized.db`, `PUID=1000`, `PGID=1000`; it exposes `8080`, declares `/data` as a volume, and defines a `wget` health check against `/up`.
- `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, and `BASE_URL` are read from the environment; `BASE_URL` is authoritative over the database setting, and the settings UI becomes read-only when it is set.
- Upstream publishes `ghcr.io/itemizedapp/itemized` for `linux/amd64` and `linux/arm64` with `X.Y.Z`, `X.Y`, `latest`, and `sha-*` tags. The current release is `1.6.0`.
- itemized supports `AUTH_MODE=home_assistant` with `HA_TRUSTED_PROXIES` (default `172.30.32.2/32`) and `HA_APP_SLUG`. In that mode it authenticates from Supervisor's `X-Remote-User-*` headers only when the direct peer matches the trusted proxies, provisions and syncs users through `user_identities`, maps `system-admin` to Admin, disables local/OIDC login, and keeps Bearer API tokens working from any peer.
- In HA mode itemized derives QR label URLs from `HA_APP_SLUG` as `<proto>://<host>/app/<slug>`, follows HA Core's `X-Forwarded-Host`/`X-Forwarded-Proto` when `TRUST_PROXY=true`, and the SPA implements HA's `home-assistant/subscribe-properties` route forwarding so printed label deep links open the matching item.
- Supervisor exposes `/addons/self/info` to an App without extra permissions (App API bypass), both through `SUPERVISOR_SOCKET` (`/run/supervisor/api/supervisor.sock`) and the `http://supervisor` TCP fallback with `SUPERVISOR_TOKEN`.
- The `subpath-ingress` capability sets the session cookie `Path` to the resolved ingress prefix, so a rotated ingress token invalidates the old cookie and requires a new login. This is expected behavior, not a wrapper bug.

## Goals / Non-Goals

**Goals:**

- One install path that works on HAOS with no local build, no extra services, and no backend fork.
- A wrapper that stays a thin layer over the upstream image so every upstream fix arrives by rebuilding only.
- Deterministic, testable option translation with no shell evaluation of user input.
- Release metadata that can never advertise an image tag that was not published.
- No separate itemized setup or sign-in for normal Home Assistant panel use.
- QR labels that open the matching item through the stable HA app-panel URL.

**Non-Goals:**

- Bundling `itemized-hass`, a reverse proxy, TLS termination, or Supervisor API access.
- Local or OIDC sign-in while `auth_mode` is `home_assistant`; switching to `local` is the supported escape hatch.
- Exposing itemized settings in the App Configuration tab beyond `auth_mode`, `base_url`, and `trust_proxy`.
- Exposing or customizing `HA_TRUSTED_PROXIES`; the Supervisor peer default is the security boundary.
- Supporting architectures upstream does not publish (`armv7`, `armhf`, `i386`).

## Decisions

### Thin wrapper on the upstream Alpine image

`itemized/Dockerfile` uses `ARG BUILD_FROM` + `FROM ${BUILD_FROM}`, installs `jq` and `curl`, copies the launcher, and sets the launcher as the entrypoint. `curl` is required for the App's Supervisor Unix-socket lookup; `jq` remains the option parser. This keeps the upstream binary, embedded web assets, health check, and `su-exec` behavior intact.

Alternatives considered:

- **Home Assistant base image + copied binary**: would require rebuilding or extracting the binary and replicating the embedded assets and entrypoint behavior, and would break on upstream layout changes.
- **Distroless/scratch wrapper**: impossible without either a static option parser or copying tooling; also loses the shell needed for diagnostics.

`BUILD_FROM` is supplied by `build.yaml` for Supervisor fallback builds and defaults in the Dockerfile to the currently pinned upstream version.

### Launcher delegates to the upstream entrypoint

`itemized/rootfs/usr/local/bin/run.sh` reads options, exports the environment, then `exec`s `/usr/local/bin/docker-entrypoint.sh`. The upstream entrypoint performs its `chown` and `su-exec` and finally `exec`s `/usr/local/bin/itemized`, so the final PID 1 is itemized and receives `SIGTERM`.

Alternatives considered:

- **`exec /usr/local/bin/itemized` directly**: simpler, but skips `/data` preparation and drops the upstream PUID/PGID behavior; SQLite files created by root would then conflict with the non-root user.
- **Keep the upstream entrypoint and pass `run.sh` as an argument**: upstream passes its arguments to itemized, so `run.sh` would become an itemized CLI argument. The wrapper must replace the entrypoint.

### `jq` for options parsing

The base image is Alpine, so `apk add --no-cache jq` is a tiny, reliable dependency. `jq` handles JSON string escaping correctly. A `sed`/`grep` parser would be smaller but fragile for escaped quotes, unicode, and type confusion.

The launcher never uses `eval`. Values arrive through `jq -r`, are trimmed, and are exported with double-quoted assignments. `trust_proxy` is accepted only when `jq -e '.trust_proxy == true'` succeeds.

`base_url` is trimmed of surrounding whitespace. Empty results leave `BASE_URL` unset. Values containing control characters (`\u0000`-`\u001f`, `\u007f`) cause a logged, non-zero exit rather than silently changing a user's URL. A missing options file means defaults; a present but invalid JSON file fails startup so Home Assistant shows the failure.

### Testability seams in the launcher

The launcher honors environment overrides that Home Assistant never sets:

- `OPTIONS_FILE` (default `/data/options.json`)
- `ITEMIZED_EXEC` (default `/usr/local/bin/docker-entrypoint.sh`)
- `CURL` (default `curl`) so slug-discovery tests can use a fixture stub instead of a Supervisor socket
- `SUPERVISOR_SOCKET` (set by Supervisor in production; tests can point it at a fixture or leave it unset for a controlled failure)

Tests point `OPTIONS_FILE` at a fixture, `ITEMIZED_EXEC` at a stub that prints the environment, and `CURL` at a stub that returns a fixed self-info response, so the launcher contract is testable without running itemized, Supervisor, or root. These are documented as internal test seams, not App options.

### App definition choices

- `image: ghcr.io/itemizedapp/itemized-ha-app` with `version: 1.6.0`; the Supervisor pulls `ghcr.io/itemizedapp/itemized-ha-app:1.6.0`.
- `arch: [amd64, aarch64]`; `build.yaml` maps `aarch64` to the upstream `linux/arm64` image through Docker platform selection.
- `auth_mode: list(home_assistant|local)` with default `home_assistant`. Home Assistant is the identity source in the default mode; `local` is the opt-in escape hatch for direct-port, non-HA, or troubleshooting use.
- `base_url: url?` is advanced and unset by default (no empty-string default, which Supervisor's URL validator rejects). Unset leaves slug-derived HA panel URLs in control; a value pins labels to a canonical LAN/public URL and makes itemized's own Base URL setting read-only.
- `trust_proxy: bool` remains for local mode. Home Assistant mode forces `TRUST_PROXY=true` because itemized needs Supervisor/HA Core's forwarded host and protocol to derive the app-panel URL.
- `ports: {"8080/tcp": null}` plus `ports_description` so the port is opt-in and labeled. In HA mode the direct port only serves Bearer API tokens from non-Supervisor peers; the UI remains available through Ingress.
- `panel_admin: false` so household members who are not HA administrators can open the sidebar panel. In HA mode itemized accepts the Home Assistant user; in local mode itemized enforces its own login.
- `panel_icon: mdi:package-variant-closed`, `panel_title: Itemized`.
- No `startup`, `boot`, or `watchdog`: `startup` and `boot` duplicate Home Assistant defaults, `watchdog` is deprecated in favor of the Docker `HEALTHCHECK` that the upstream image already defines against `/up`.
- `repository.yaml` maintainer is `Christopher Hagerman <chris.hagerman@me.com>`, matching the repository owner's git identity.
- MIT license text follows the existing `itemized-hass` convention: `Copyright (c) 2026 itemized contributors`.

### Home Assistant authentication mode

`auth_mode` defaults to `home_assistant`; the launcher exports `AUTH_MODE=home_assistant`, keeps `TRUST_INGRESS_HEADER=true`, and forces `TRUST_PROXY=true`. In `local` mode it exports `AUTH_MODE=local` and honors the existing `trust_proxy` option.

The launcher discovers its own Supervisor slug once at startup for `HA_APP_SLUG`:

1. Use `SUPERVISOR_SOCKET` when set and call `GET /addons/self/info` over the App's Unix socket. The App socket is identified by Supervisor as this App, and the self endpoint is in the App API bypass, so no `hassio_api`/`homeassistant_api` is added.
2. Fall back to `http://supervisor/addons/self/info` with `SUPERVISOR_TOKEN` when the socket is unavailable (for example when the slug is too long for a socket).
3. On lookup failure, log a warning and continue without `HA_APP_SLUG`. Authentication still works; labels fall back to the request-derived URL until a `base_url` is configured.

`BASE_URL` is exported only when the advanced `base_url` option is non-empty. Otherwise itemized derives `<proto>://<host>/app/<slug>` from `HA_APP_SLUG` and the forwarded host/protocol, and its SPA route forwarding turns `/go/i/42` into the matching item. This removes the rotating-ingress-token problem for printed labels without requiring a published port. A canonical `base_url` (for example a Nabu Casa or HTTPS hostname) remains available when labels printed from a LAN browser must resolve remotely.

Because Supervisor merges new option defaults into persisted options, existing installs move to `home_assistant` on upgrade. The database is preserved, HA users are provisioned on first request, and setting `auth_mode: local` restores local login. Release notes must call this out. The first Home Assistant administrator to open the App becomes the itemized administrator; a non-admin first request stays a member.

Alternatives considered:

- **Keep local login as the default**: safer for upgrade, but leaves the add-on's primary UX problem unsolved and is not the reason this App exists.
- **`auto` mode keyed on database existence**: gives fresh installs HA and existing installs local, but adds a hidden behavior and a third schema value for little benefit on a new App. Rejected in favor of an explicit default plus the `local` escape hatch.
- **Hardcode `HA_APP_SLUG` or the repo-prefixed slug in the image**: the `<repo-id>_` prefix and host vary per install. The slug comes from Supervisor; the host comes from the request or the user's canonical `base_url`.

### Release pipeline ordering

1. Validate the version (`^\d+\.\d+\.\d+$`) and confirm the upstream image exists with `docker buildx imagetools inspect`.
2. Build and push `ghcr.io/itemizedapp/itemized-ha-app` for `linux/amd64` and `linux/arm64` with tags `<version>` and `latest`.
3. Only then update `itemized/config.yaml`, `itemized/build.yaml`, and `itemized/CHANGELOG.md` and open a pull request.

This order enforces the invariant that any version visible in `config.yaml` already has a published image. If the push fails, metadata stays at the previous version.

The initial bootstrap has a chicken-and-egg window: the first commit must either keep the repository private/unannounced until the first workflow run publishes `1.6.0`, or publish the image manually before announcing the repository. The migration plan below uses the workflow.

### Release PR token

The workflow opens the metadata pull request with a fine-grained PAT stored as `RELEASE_PR_TOKEN` (contents: write, pull requests: write on this repository). A PR created with the default `GITHUB_TOKEN` does not trigger the lint workflow, so the release PR would skip required checks. The image push still uses `GITHUB_TOKEN` with `packages: write`.

`repository_dispatch` uses a separate token on the `itemized` side (fine-grained, contents: write on `itemized-ha-app`) and follows the same event contract documented in the README.

### CI layout

- `lint.yaml` on `push` and `pull_request`:
  - PyYAML parse of `repository.yaml`, `itemized/config.yaml`, `itemized/build.yaml`, and `itemized/translations/en.yaml`.
  - `shellcheck` over `itemized/rootfs/usr/local/bin/run.sh` and test scripts.
  - `hadolint` over `itemized/Dockerfile`.
  - `tests/run-launcher-tests.sh`.
  - `frenck/action-addon-linter@v2` with `path: ./itemized`.
- `release.yaml` on `repository_dispatch` (`itemized-release`) and `workflow_dispatch` (`version` input):
  - Version and upstream-image verification.
  - Single-arch smoke build before the multi-arch push to catch entrypoint/layout regressions.
  - Multi-arch push with OCI and `io.hass.*` labels.
  - Metadata update script and PR creation.
- `tests/smoke.sh` is runnable locally and reused by the release workflow for the amd64 smoke image.

## Risks / Trade-offs

- **Upstream image layout changes (entrypoint path, user, `/data` handling)** -> `build.yaml` pins a fixed upstream version; the release workflow smoke-tests the wrapper before pushing, so a layout break fails the release instead of reaching users.
- **GHCR package visibility** -> Home Assistant cannot pull a private package anonymously. The package must be public. Document this as a release prerequisite; the first manual publish must set visibility before announcing the repository.
- **`chown -R /data` at every start** -> inherited upstream behavior and appropriate for HAOS; negligible for a household SQLite database.
- **Ingress token rotation logs local-mode users out** -> inherent to per-token cookie paths in itemized local mode. Document it in `DOCS.md`; HA mode is stateless and unaffected.
- **Users set `base_url` to an ingress URL** -> QR labels embed a token that later changes. Document that `base_url` must be a durable LAN or public URL and never the ingress URL.
- **Release PR automation tokens** -> a missing or under-scoped `RELEASE_PR_TOKEN` fails after the image push. Metadata stays unchanged and re-running the workflow is safe because the branch name is deterministic (`release/v<version>`).
- **`latest` tag drift** -> installed users are pinned by `config.yaml` version and are unaffected; `latest` only affects manual pulls. Only stable `X.Y.Z` versions are accepted.
- **Icon/logo mismatch with upstream branding** -> derive both from the existing upstream `icon-maskable-512.png` and keep them in the App directory so later branding changes are explicit.
- **`auth_mode` default flips existing installs** -> Supervisor merges new defaults into persisted options. Data is preserved and HA auth works through Ingress, but local/OIDC login stops until the user selects `local`; release notes and DOCS must make the switch explicit.
- **Slug lookup failure** -> without `HA_APP_SLUG`, labels fall back to the request-derived ingress URL and may not survive token rotation. Log a warning and document setting a canonical `base_url`; do not block startup on a Supervisor hiccup.
- **Direct-port UI in HA mode** -> non-Supervisor peers cannot provide trusted headers and local login is disabled, so the result is 403 except for Bearer-token API calls. Document that the sidebar panel is the UI path and the port is for API clients.
- **`TRUST_PROXY=true` on the published port** -> direct clients can spoof forwarded headers for rate limiting, but cannot forge HA identity because auth trust is bound to the TCP peer. Document the distinction.
- **Request-derived base URL host** -> labels printed from a LAN browser embed the LAN host and may not resolve remotely; set a canonical Nabu Casa/HTTPS `base_url` for those labels.
- **First-admin bootstrap** -> a household with no HA administrator who opens the App has no itemized admin until one does. Document that an HA admin must open it first.
- **`curl` in the image** -> adds a small package but is needed for the Unix-socket lookup; keep the TCP fallback for older/edge Supervisors.

## Migration Plan

The repository starts greenfield, but the Home Assistant mode arrives with a later upstream itemized release. Existing App installs upgrade in place:

1. Scaffold the repository files with `version: 1.6.0` and build sources pinned to `ghcr.io/itemizedapp/itemized:1.6.0`.
2. Run the release workflow manually for `1.6.0` (or publish the wrapper image manually) before announcing the repository. This guarantees the image exists before users add the repository.
3. Merge the release pull request. The package must be public.
4. Ship the HA-mode launcher and App options with the upstream itemized release that contains `AUTH_MODE`/`HA_APP_SLUG`; the release workflow's metadata PR bumps the App version and build sources together.
5. Upgrading users keep `/data/itemized.db`. On first request in HA mode, itemized provisions the Home Assistant user and syncs role/display name. Selecting `auth_mode: local` restores local login; this is the supported fallback for direct-port or non-HA use.
6. Rollback: revert the metadata PR or redeploy the previous App version. The previous wrapper image tags remain available; SQLite data persists in `/data` across downgrades, though upstream migrations may not be reversible, so back up `/data/itemized.db` before downgrading.

## Open Questions

None. The `panel_admin` choice is recorded as an assumption above and can be flipped without changing the specs.
