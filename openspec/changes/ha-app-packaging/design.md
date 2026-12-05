# Design

## Context

See `proposal.md` for motivation and the three delta specs for required behavior.

Facts verified in the sibling `../itemized` checkout that shape the wrapper:

- Runtime image is `alpine:3.21` with `ca-certificates`, `tzdata`, and `su-exec`.
- Binary is `/usr/local/bin/itemized`; entrypoint is `/usr/local/bin/docker-entrypoint.sh`.
- The upstream entrypoint runs as root, creates and `chown`s the `DB_PATH` directory to `PUID:PGID` (default `1000:1000`), then `exec`s the binary with `su-exec`.
- Image defaults are `PORT=8080`, `DB_PATH=/data/itemized.db`, `PUID=1000`, `PGID=1000`; it exposes `8080`, declares `/data` as a volume, and defines a `wget` health check against `/up`.
- `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, and `BASE_URL` are read from the environment; `BASE_URL` is also editable in itemized's UI, where the database value takes precedence.
- Upstream publishes `ghcr.io/itemizedapp/itemized` for `linux/amd64` and `linux/arm64` with `X.Y.Z`, `X.Y`, `latest`, and `sha-*` tags. The current release is `1.6.0`.
- The `subpath-ingress` capability sets the session cookie `Path` to the resolved ingress prefix, so a rotated ingress token invalidates the old cookie and requires a new login. This is expected behavior, not a wrapper bug.

## Goals / Non-Goals

**Goals:**

- One install path that works on HAOS with no local build, no extra services, and no backend fork.
- A wrapper that stays a thin layer over the upstream image so every upstream fix arrives by rebuilding only.
- Deterministic, testable option translation with no shell evaluation of user input.
- Release metadata that can never advertise an image tag that was not published.

**Non-Goals:**

- Bundling `itemized-hass`, a reverse proxy, TLS termination, or Supervisor API access.
- Mapping Home Assistant users to itemized accounts or bypassing itemized login.
- Exposing itemized settings in the App Configuration tab beyond `base_url` and `trust_proxy`.
- Supporting architectures upstream does not publish (`armv7`, `armhf`, `i386`).

## Decisions

### Thin wrapper on the upstream Alpine image

`itemized/Dockerfile` uses `ARG BUILD_FROM` + `FROM ${BUILD_FROM}`, installs `jq`, copies the launcher, and sets the launcher as the entrypoint. This keeps the upstream binary, embedded web assets, health check, and `su-exec` behavior intact.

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

The launcher honors two environment overrides that Home Assistant never sets:

- `OPTIONS_FILE` (default `/data/options.json`)
- `ITEMIZED_EXEC` (default `/usr/local/bin/docker-entrypoint.sh`)

Tests point `OPTIONS_FILE` at a fixture and `ITEMIZED_EXEC` at a stub that prints the environment, so the launcher contract is testable without running itemized or using root. These are documented as internal test seams, not App options.

### App definition choices

- `image: ghcr.io/itemizedapp/itemized-ha-app` with `version: 1.6.0`; the Supervisor pulls `ghcr.io/itemizedapp/itemized-ha-app:1.6.0`.
- `arch: [amd64, aarch64]`; `build.yaml` maps `aarch64` to the upstream `linux/arm64` image through Docker platform selection.
- `ports: {"8080/tcp": null}` plus `ports_description` so the port is opt-in and labeled.
- `panel_admin: false` so household members who are not HA administrators can open the sidebar panel. Itemized still enforces its own login. This is an assumption; change it to `true` if the panel should be admin-only.
- `panel_icon: mdi:package-variant-closed`, `panel_title: Itemized`.
- No `startup`, `boot`, or `watchdog`: `startup` and `boot` duplicate Home Assistant defaults, `watchdog` is deprecated in favor of the Docker `HEALTHCHECK` that the upstream image already defines against `/up`.
- `repository.yaml` maintainer is `Christopher Hagerman <chris.hagerman@me.com>`, matching the repository owner's git identity.
- MIT license text follows the existing `itemized-hass` convention: `Copyright (c) 2026 itemized contributors`.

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
- **Ingress token rotation logs users out** -> inherent to per-token cookie paths in itemized. Document it in `DOCS.md` rather than adding auth bypass.
- **Users set `base_url` to an ingress URL** -> QR labels embed a token that later changes. Document that `base_url` must be a durable LAN or public URL and never the ingress URL.
- **Release PR automation tokens** -> a missing or under-scoped `RELEASE_PR_TOKEN` fails after the image push. Metadata stays unchanged and re-running the workflow is safe because the branch name is deterministic (`release/v<version>`).
- **`latest` tag drift** -> installed users are pinned by `config.yaml` version and are unaffected; `latest` only affects manual pulls. Only stable `X.Y.Z` versions are accepted.
- **Icon/logo mismatch with upstream branding** -> derive both from the existing upstream `icon-maskable-512.png` and keep them in the App directory so later branding changes are explicit.

## Migration Plan

Greenfield repository, so there is no data or user migration.

1. Scaffold the repository files with `version: 1.6.0` and build sources pinned to `ghcr.io/itemizedapp/itemized:1.6.0`.
2. Run the release workflow manually for `1.6.0` (or publish the wrapper image manually) before announcing the repository. This guarantees the image exists before users add the repository.
3. Merge the release pull request. The package must be public.
4. Rollback: revert the metadata PR or redeploy the previous App version. The previous wrapper image tags remain available; SQLite data persists in `/data` across downgrades, though upstream migrations may not be reversible, so back up `/data/itemized.db` before downgrading.

## Open Questions

None. The `panel_admin` choice is recorded as an assumption above and can be flipped without changing the specs.
