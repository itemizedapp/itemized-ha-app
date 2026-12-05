# Spec Delta

## Purpose

Defines how the wrapper container turns Home Assistant App options into itemized's runtime contract while preserving ingress behavior, durable `/data` storage, itemized authentication, and clean process shutdown.

## ADDED Requirements

### Requirement: Ingress-safe environment defaults
The launcher SHALL export `PORT=8080`, `DB_PATH=/data/itemized.db`, and `TRUST_INGRESS_HEADER=true` on every start.

#### Scenario: Default start
- **WHEN** the App starts with empty or absent options
- **THEN** `PORT` is `8080`, `DB_PATH` is `/data/itemized.db`, and `TRUST_INGRESS_HEADER` is `true`

#### Scenario: Ingress requests use the dynamic prefix
- **WHEN** itemized receives a request carrying `X-Ingress-Path: /api/hassio_ingress/<token>`
- **THEN** the server resolves that prefix per request and the SPA shell contains the matching `itemized-base-path` value

### Requirement: Optional durable base URL
The launcher SHALL set `BASE_URL` only when the `base_url` option contains a non-whitespace value, after trimming surrounding whitespace.

#### Scenario: Empty base URL is omitted
- **WHEN** `base_url` is missing, `null`, an empty string, or only whitespace
- **THEN** `BASE_URL` is not exported and itemized falls back to its normal request-derived behavior

#### Scenario: Configured base URL is exported
- **WHEN** `base_url` is `https://home.example.com/itemized` with surrounding whitespace
- **THEN** `BASE_URL` is exported as `https://home.example.com/itemized`

#### Scenario: Ingress URL is never used as a durable base URL
- **WHEN** the App runs only through Home Assistant Ingress and `base_url` is unset
- **THEN** printed QR payloads do not contain an ingress token

### Requirement: Optional reverse-proxy trust
The launcher SHALL export `TRUST_PROXY=true` only when the `trust_proxy` option is JSON `true`, and SHALL export `TRUST_PROXY=false` for every other value.

#### Scenario: Trust proxy enabled
- **WHEN** `trust_proxy` is `true`
- **THEN** `TRUST_PROXY` is exported as `true`

#### Scenario: Trust proxy disabled by default
- **WHEN** `trust_proxy` is missing, `null`, `false`, or not a JSON boolean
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

### Requirement: Itemized authentication is preserved
The App SHALL keep itemized's normal local login mandatory and SHALL NOT bypass authentication, trust Home Assistant user headers, or map Home Assistant identities.

#### Scenario: Ingress user is unauthenticated
- **WHEN** a request arrives through Ingress without an itemized session or API token
- **THEN** itemized presents its own login flow

#### Scenario: Forged identity headers are ineffective
- **WHEN** a client sends `X-Remote-User-*` or similar identity headers
- **THEN** itemized does not authenticate the request from those headers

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
The App image SHALL reuse the published upstream itemized runtime image and binary and SHALL add only the launcher and the tools needed to read App options.

#### Scenario: Rebuilding for a new upstream release
- **WHEN** the wrapper image is rebuilt against a newer upstream itemized image
- **THEN** the same itemized binary, web assets, and health endpoint are used without copying or recompiling the application

### Requirement: Automated launcher tests
The repository SHALL include automated tests that exercise the launcher against options-file fixtures and assert the resulting environment contract.

#### Scenario: Default fixture
- **WHEN** the test suite runs with empty or `{}` options
- **THEN** it asserts `PORT=8080`, `DB_PATH=/data/itemized.db`, `TRUST_INGRESS_HEADER=true`, no `BASE_URL`, and `TRUST_PROXY=false`

#### Scenario: Populated fixture
- **WHEN** the test suite runs with a populated `base_url` and `trust_proxy: true`
- **THEN** it asserts both values are exported correctly

#### Scenario: Whitespace and null fixture
- **WHEN** the test suite runs with a null, empty, or whitespace-only `base_url`
- **THEN** it asserts `BASE_URL` is not exported

#### Scenario: Injection fixture
- **WHEN** the test suite runs with shell metacharacters in `base_url`
- **THEN** it asserts no command executes and the literal value is preserved or rejected as invalid

### Requirement: Docker smoke verification
The repository SHALL provide a local smoke test that builds the wrapper image and verifies startup, Ingress rendering, and persistence against a temporary `/data` directory.

#### Scenario: Health endpoint responds
- **WHEN** the smoke test starts the image with a sample `options.json`
- **THEN** `GET /up` returns `200 OK`

#### Scenario: Ingress prefix is rendered
- **WHEN** the smoke test requests `GET /` with `X-Ingress-Path: /api/hassio_ingress/testtoken`
- **THEN** the response contains `<meta name="itemized-base-path" content="/api/hassio_ingress/testtoken">`

#### Scenario: Database persists on disk
- **WHEN** the smoke test stops the container
- **THEN** `/data/itemized.db` exists in the mounted temporary directory
