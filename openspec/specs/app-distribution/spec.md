# app-distribution Specification

## Purpose


Defines the installable Home Assistant App repository and App definition so users can add the repository once, install Itemized from the App store, and open it from the sidebar with no manual container setup.

## Requirements


### Requirement: One-click App repository installation
The repository SHALL identify itself as a Home Assistant App repository and SHALL provide a README badge that opens the user's Home Assistant instance with this repository pre-filled.

#### Scenario: Repository metadata is discoverable
- **WHEN** a user adds `https://github.com/itemizedapp/itemized-ha-app` as an App repository
- **THEN** Home Assistant reads `repository.yaml` and displays the repository name `Itemized` with its URL and maintainer

#### Scenario: Badge opens the App repository dialog
- **WHEN** the README badge is clicked
- **THEN** the browser navigates to `https://my.home-assistant.io/redirect/supervisor_add_addon_repository/?repository_url=https%3A%2F%2Fgithub.com%2Fitemizedapp%2Fitemized-ha-app`

### Requirement: App identity and architecture support
The App definition SHALL declare the name `Itemized`, slug `itemized`, the upstream-matching SemVer version, the prebuilt wrapper image, and support for `amd64` and `aarch64`.

#### Scenario: Supported architecture
- **WHEN** the App store is opened on Home Assistant OS running `amd64` or `aarch64`
- **THEN** Itemized is offered for installation

#### Scenario: Unsupported architecture
- **WHEN** the App store runs on an architecture outside `amd64` and `aarch64`
- **THEN** Itemized is not offered for installation

#### Scenario: Prebuilt image avoids local builds
- **WHEN** a user installs a published App version
- **THEN** Home Assistant pulls `ghcr.io/itemizedapp/itemized-ha-app` at the declared version instead of building the image on the device

### Requirement: Ingress sidebar panel
The App SHALL enable Home Assistant Ingress on port `8080` and SHALL present an Itemized panel in the sidebar with the `mdi:package-variant-closed` icon and the title `Itemized`.

#### Scenario: Sidebar panel opens Itemized
- **WHEN** a user selects the Itemized sidebar panel
- **THEN** Home Assistant loads the App through its Ingress URL and itemized renders beneath the per-request ingress prefix

#### Scenario: Panel availability follows App configuration
- **WHEN** the App declares `panel_admin: false`
- **THEN** users without administrator rights can open the panel and still must authenticate with their itemized account

### Requirement: Optional direct port is disabled by default
The App SHALL declare `8080/tcp` as an optional published port with a human-readable description and SHALL leave it unmapped by default.

#### Scenario: Ingress-only installation
- **WHEN** a user installs the App without changing the network configuration
- **THEN** no host port is published and the App remains reachable through Ingress only

#### Scenario: User enables LAN access
- **WHEN** a user maps `8080/tcp` to a host port in local mode
- **THEN** itemized is reachable directly on that port for LAN access, QR scanning, or external API clients

#### Scenario: Direct access in Home Assistant mode
- **WHEN** the optional port is published while `auth_mode` is `home_assistant`
- **THEN** non-Supervisor peers can use Bearer API tokens but cannot sign in through the UI; the sidebar panel remains the UI path

### Requirement: Inherited health check
The App SHALL rely on the upstream image's Docker `HEALTHCHECK` against the itemized `/up` endpoint and SHALL NOT declare the deprecated Home Assistant `watchdog` option.

#### Scenario: Healthy App
- **WHEN** the inherited health check requests `http://127.0.0.1:8080/up` and itemized returns `200 OK`
- **THEN** the container is reported healthy and Home Assistant keeps the App running

#### Scenario: Unhealthy App
- **WHEN** the inherited health check cannot obtain a successful `/up` response
- **THEN** the container is reported unhealthy under Home Assistant's normal behavior

### Requirement: Minimal App options
The App SHALL expose only `auth_mode`, `base_url`, and `trust_proxy` as user-editable options and SHALL NOT duplicate itemized settings that are editable in the web UI.

#### Scenario: Default options
- **WHEN** the App is installed with default configuration
- **THEN** `auth_mode` is `home_assistant`, `base_url` is unset (an optional advanced URL), and `trust_proxy` is `false`

#### Scenario: Local authentication opt-in
- **WHEN** a user selects `auth_mode: local`
- **THEN** itemized requires its normal local login and honors the `trust_proxy` option

#### Scenario: Options stay limited to deployment concerns
- **WHEN** a user opens the App Configuration tab
- **THEN** only `auth_mode`, `base_url`, and `trust_proxy` are offered, while OIDC, AI, and other itemized settings remain in itemized's own Settings UI

### Requirement: Startup and boot behavior
The App definition SHALL declare `init: false` and SHALL omit `startup` and `boot` so Home Assistant's defaults (application startup and automatic boot) apply.

#### Scenario: Home Assistant starts
- **WHEN** Home Assistant boots and the App is installed
- **THEN** the Itemized App starts automatically as an application service

#### Scenario: Custom startup command
- **WHEN** the App container starts
- **THEN** no Supervisor init system is assumed and the image's own launcher controls the process

### Requirement: Pinned fallback build sources
The App SHALL include `build.yaml` mapping each supported architecture to the matching upstream `itemized` image for the declared version so local or fallback builds use the same release.

#### Scenario: Fallback build uses the pinned upstream image
- **WHEN** Home Assistant builds the App locally because the prebuilt image is unavailable
- **THEN** `amd64` and `aarch64` builds start from `ghcr.io/itemizedapp/itemized` at the App's declared version

### Requirement: Repository and in-App documentation
The repository SHALL document installation, Ingress access, Home Assistant authentication, `auth_mode`, `base_url` for durable QR labels, the optional port, and pairing with the `itemized-hass` integration (including a 1-click HACS repository link before the integration setup link), and the App SHALL ship documentation for the same topics in its Documentation tab.

#### Scenario: New user reads the repository README
- **WHEN** a user visits the repository
- **THEN** the README explains the one-click install, opening the App from the sidebar, the default Home Assistant sign-in, `local` mode, configuring `base_url`, the optional port, and pairing with `itemized-hass` using the 1-click HACS repository redirect (`https://my.home-assistant.io/redirect/hacs_repository/?owner=itemizedapp&repository=itemized-hass&category=integration`) before the `config_flow_start` link, automatic local-App detection, browser pairing, and manual token fallback

#### Scenario: Installed user reads App documentation
- **WHEN** a user opens the App Documentation tab
- **THEN** it explains Home Assistant sign-in and the first-admin bootstrap, switching to local login, that a rotated Ingress token requires local re-login, how the slug-derived label URL works, when to set a canonical `base_url`, how `itemized-hass` auto-detects the App and pairs via browser approval (with the internal `<slug-with-dashes>:8080` URL and manual API token documented as fallback), and how the optional published port behaves in each auth mode

### Requirement: Repository branding assets
The repository SHALL include MIT licensing and the App SHALL include a `256x256` icon and a logo suitable for the Home Assistant App store.

#### Scenario: App store shows branding
- **WHEN** the App appears in the Home Assistant App store
- **THEN** its icon and logo render, and the repository declares an MIT license
