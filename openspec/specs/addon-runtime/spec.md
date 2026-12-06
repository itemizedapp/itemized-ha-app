# addon-runtime Specification

## Purpose


Defines how the wrapper container turns Home Assistant App options into itemized's runtime contract while preserving ingress behavior, durable `/data` storage, selectable local or Home Assistant authentication, stable label URLs, and clean process shutdown.

## Requirements


### Requirement: Ingress-safe environment defaults
The launcher SHALL export `PORT=8080`, `DB_PATH=/data/itemized.db`, and `TRUST_INGRESS_HEADER=true` on every start.

#### Scenario: Default start
- **WHEN** the App starts with empty or absent options
- **THEN** `PORT` is `8080`, `DB_PATH` is `/data/itemized.db`, `TRUST_INGRESS_HEADER` is `true`, and `AUTH_MODE` is `home_assistant`

#### Scenario: Ingress requests use the dynamic prefix
- **WHEN** itemized receives a request carrying `X-Ingress-Path: /api/hassio_ingress/<token>`
- **THEN** the server resolves that prefix per request and the SPA shell contains the matching `itemized-base-path` value

### Requirement: Optional durable base URL
The launcher SHALL set `BASE_URL` only when the advanced `base_url` option contains a non-whitespace value, after trimming surrounding whitespace. When it is unset in Home Assistant mode, itemized SHALL derive label URLs from `HA_APP_SLUG` as `<scheme>://<host>/app/<slug>`.

#### Scenario: Empty base URL is omitted
- **WHEN** `base_url` is missing, `null`, an empty string, or only whitespace
- **THEN** `BASE_URL` is not exported and itemized derives the Home Assistant app-panel URL from `HA_APP_SLUG`

#### Scenario: Configured base URL is exported
- **WHEN** `base_url` is `https://home.example.com/itemized` with surrounding whitespace
- **THEN** `BASE_URL` is exported as `https://home.example.com/itemized` and itemized's own Base URL setting is read-only

#### Scenario: Ingress URL is never used as a durable base URL
- **WHEN** the App runs only through Home Assistant Ingress and `base_url` is unset
- **THEN** printed QR payloads use the stable HA app-panel URL and do not contain a rotating ingress token

#### Scenario: Canonical URL overrides the derived panel URL
- **WHEN** `base_url` is set to a Nabu Casa or HTTPS hostname
- **THEN** printed labels use that canonical URL instead of the request-derived host

### Requirement: Reverse-proxy trust selection
The launcher SHALL export `TRUST_PROXY=true` in Home Assistant mode so itemized can use HA Core's forwarded host/protocol. In local mode it SHALL export `TRUST_PROXY=true` only when the `trust_proxy` option is JSON `true`.

#### Scenario: Home Assistant mode forces trust
- **WHEN** `auth_mode` is `home_assistant`
- **THEN** `TRUST_PROXY` is exported as `true` regardless of the `trust_proxy` option

#### Scenario: Trust proxy enabled locally
- **WHEN** `auth_mode` is `local` and `trust_proxy` is `true`
- **THEN** `TRUST_PROXY` is exported as `true`

#### Scenario: Trust proxy disabled locally by default
- **WHEN** `auth_mode` is `local` and `trust_proxy` is missing, `null`, `false`, or not a JSON boolean
- **THEN** `TRUST_PROXY` is exported as `false`

### Requirement: Option values are treated as data
The launcher SHALL pass option values as environment data without evaluating them as shell code and SHALL fail startup with a clear log message when a value contains control characters.

#### Scenario: Shell metacharacters stay literal
- **WHEN** `base_url` contains `$(command)`, backticks, semicolons, or quotes
- **THEN** the value is exported literally, no command is executed, and itemized receives the exact string

#### Scenario: Control characters are rejected
- **WHEN** `base_url` contains a newline, carriage return, or other control character after trimming
- **THEN** the launcher exits non-zero and logs that the option is invalid instead of starting itemized

### Requirement: Malformed options fail visibly
The launcher SHALL treat a missing or empty options file as defaults and SHALL fail startup with a logged error when the options file exists but is not valid JSON.

#### Scenario: Missing options file
- **WHEN** `/data/options.json` does not exist
- **THEN** the launcher applies defaults and starts itemized

#### Scenario: Invalid JSON
- **WHEN** `/data/options.json` cannot be parsed
- **THEN** the App logs a clear error and does not start itemized

#### Scenario: Invalid auth mode
- **WHEN** `/data/options.json` contains an `auth_mode` other than `home_assistant` or `local`
- **THEN** the launcher logs the invalid option and does not start itemized

### Requirement: Authentication mode selection
The App SHALL expose `auth_mode` with `home_assistant` and `local` values, defaulting to `home_assistant`, and the launcher SHALL export the matching `AUTH_MODE`. An unsupported value SHALL fail startup with a clear log message.

#### Scenario: Default mode
- **WHEN** the App starts without an `auth_mode` option
- **THEN** `AUTH_MODE` is `home_assistant`

#### Scenario: Local mode
- **WHEN** `auth_mode` is `local`
- **THEN** `AUTH_MODE` is `local`

#### Scenario: Invalid mode
- **WHEN** `auth_mode` is not `home_assistant` or `local`
- **THEN** the launcher exits non-zero and logs the invalid option instead of starting itemized

### Requirement: Home Assistant authentication
In `home_assistant` mode itemized SHALL authenticate requests from Supervisor's `X-Remote-User-Id`, `X-Remote-User-Name`, `X-Remote-User-Display-Name`, and `X-Remote-User-Groups` headers only when the direct TCP peer is a trusted Supervisor address, and SHALL provision and synchronize the corresponding itemized user.

#### Scenario: Trusted Home Assistant user is signed in
- **WHEN** a request reaches itemized through Supervisor Ingress with `X-Remote-User-Id` and `X-Remote-User-Groups`
- **THEN** itemized signs in the matching user without asking for an itemized password

#### Scenario: Home Assistant role sync
- **WHEN** the Home Assistant groups include `system-admin`
- **THEN** the itemized user has the Admin role; otherwise the user has the Member role

#### Scenario: Untrusted identity headers are ignored
- **WHEN** a client outside the trusted Supervisor peers sends `X-Remote-User-*` headers
- **THEN** itemized does not authenticate the request from those headers

#### Scenario: Local and OIDC login are unavailable
- **WHEN** `auth_mode` is `home_assistant`
- **THEN** local password, OIDC, and user-management endpoints return 403

#### Scenario: API tokens still work
- **WHEN** a client sends a valid `Authorization: Bearer itm_...` token
- **THEN** itemized authenticates the request even from an untrusted peer

### Requirement: Local authentication mode
In `local` mode itemized SHALL require its normal local login or Bearer API token and SHALL NOT authenticate from `X-Remote-User-*` headers.

#### Scenario: Local login is required
- **WHEN** a request arrives through Ingress without an itemized session or API token in local mode
- **THEN** itemized presents its own login flow

#### Scenario: Forged identity headers are ineffective locally
- **WHEN** a client sends `X-Remote-User-*` or similar identity headers in local mode
- **THEN** itemized does not authenticate the request from those headers

### Requirement: Home Assistant App slug discovery
In `home_assistant` mode the launcher SHALL discover its own Supervisor slug and export it as `HA_APP_SLUG` by calling `/addons/self/info` through `SUPERVISOR_SOCKET`, falling back to the Supervisor TCP endpoint with `SUPERVISOR_TOKEN` when the socket is unavailable. A lookup failure SHALL log a warning and continue startup.

#### Scenario: Unix socket lookup
- **WHEN** `SUPERVISOR_SOCKET` is set and returns a slug
- **THEN** the launcher exports `HA_APP_SLUG` with that slug

#### Scenario: TCP fallback
- **WHEN** `SUPERVISOR_SOCKET` is unset and `SUPERVISOR_TOKEN` is available
- **THEN** the launcher queries `http://supervisor/addons/self/info` and exports the returned slug

#### Scenario: Lookup failure does not block startup
- **WHEN** the self-info lookup fails or returns no slug
- **THEN** the launcher logs a warning, leaves `HA_APP_SLUG` unset, and still starts itemized

#### Scenario: No extra permissions
- **WHEN** the App uses the self-info endpoint
- **THEN** it does so through the existing App API bypass without enabling `hassio_api` or `homeassistant_api`

### Requirement: Persistent database storage
The container SHALL store itemized's SQLite database under `/data` so the database survives App restarts and updates.

#### Scenario: First start creates the database
- **WHEN** itemized starts with `DB_PATH=/data/itemized.db` and the file does not exist
- **THEN** the database is created at `/data/itemized.db`

#### Scenario: Restart preserves data
- **WHEN** the App is stopped and started again with the same `/data` volume
- **THEN** previously created products, settings, and sessions remain available

### Requirement: Clean process lifecycle
The launcher SHALL replace itself with the itemized process chain so itemized is the final process and receives `SIGTERM` directly; the container SHALL propagate itemized's exit status.

#### Scenario: Container stop
- **WHEN** Home Assistant stops the App
- **THEN** itemized receives `SIGTERM`, shuts down gracefully, and the container exits with itemized's status

#### Scenario: Upstream privilege drop is retained
- **WHEN** the upstream image runs as root at startup
- **THEN** the wrapper preserves the upstream `/data` preparation and non-root execution behavior before itemized runs

### Requirement: Thin wrapper image
The App image SHALL reuse the published upstream itemized runtime image and binary and SHALL add only the launcher and the tools needed to read App options and discover the App slug (`jq` and `curl`).

#### Scenario: Rebuilding for a new upstream release
- **WHEN** the wrapper image is rebuilt against a newer upstream itemized image
- **THEN** the same itemized binary, web assets, and health endpoint are used without copying or recompiling the application

### Requirement: Automated launcher tests
The repository SHALL include automated tests that exercise the launcher against options-file fixtures and assert the resulting environment contract.

#### Scenario: Default fixture
- **WHEN** the test suite runs with empty or `{}` options
- **THEN** it asserts `PORT=8080`, `DB_PATH=/data/itemized.db`, `TRUST_INGRESS_HEADER=true`, `AUTH_MODE=home_assistant`, `TRUST_PROXY=true`, and no `BASE_URL`

#### Scenario: Local fixture
- **WHEN** the test suite runs with `auth_mode: local`, a populated `base_url`, and `trust_proxy: true`
- **THEN** it asserts `AUTH_MODE=local`, `BASE_URL`, and `TRUST_PROXY=true` are exported correctly

#### Scenario: Slug discovery fixture
- **WHEN** the test suite runs with a self-info stub returning a slug
- **THEN** it asserts `HA_APP_SLUG` is exported with that slug

#### Scenario: Slug discovery failure fixture
- **WHEN** the self-info stub fails or returns no slug
- **THEN** it asserts the launcher still exits successfully without `HA_APP_SLUG` and logs a warning

#### Scenario: Invalid auth mode fixture
- **WHEN** `auth_mode` is not `home_assistant` or `local`
- **THEN** it asserts the launcher exits non-zero with a clear message

#### Scenario: Whitespace and null fixture
- **WHEN** the test suite runs with a null, empty, or whitespace-only `base_url`
- **THEN** it asserts `BASE_URL` is not exported

#### Scenario: Injection fixture
- **WHEN** the test suite runs with shell metacharacters in `base_url`
- **THEN** it asserts no command executes and the literal value is preserved or rejected as invalid

### Requirement: Docker smoke verification
The repository SHALL provide a local smoke test that builds the wrapper image and verifies startup, Ingress rendering, authentication-mode environment, and persistence against a temporary `/data` directory.

#### Scenario: Health endpoint responds
- **WHEN** the smoke test starts the image with a sample `options.json`
- **THEN** `GET /up` returns `200 OK`

#### Scenario: Ingress prefix is rendered in local mode
- **WHEN** the smoke test runs `auth_mode: local` and requests `GET /` with `X-Ingress-Path: /api/hassio_ingress/testtoken`
- **THEN** the response contains `<meta name="itemized-base-path" content="/api/hassio_ingress/testtoken">`

#### Scenario: Home Assistant headers authenticate from a trusted test peer
- **WHEN** the smoke test runs `auth_mode: home_assistant` with `HA_TRUSTED_PROXIES` covering the request source and sends `X-Remote-User-Id`/`X-Remote-User-Groups`
- **THEN** itemized returns an authenticated user without local login

#### Scenario: Slug-derived label URL
- **WHEN** the smoke test supplies a slug and requests settings with a forwarded host
- **THEN** the reported base URL contains `/app/<slug>`

#### Scenario: Database persists on disk
- **WHEN** the smoke test stops the container
- **THEN** `/data/itemized.db` exists in the mounted temporary directory

### Requirement: Consistent cold backups for SQLite WAL
The App definition SHALL configure `backup: cold` so Home Assistant Supervisor stops the App before archiving `/data` and restarts it afterward, preventing torn SQLite WAL/SHM snapshots.

#### Scenario: Backup pauses the App cleanly
- **WHEN** Home Assistant creates a full or partial backup that includes the Itemized App
- **THEN** Supervisor stops the App via `SIGTERM`, archives `/data/itemized.db` in a quiescent state without concurrent WAL writes, and restarts the App afterward
