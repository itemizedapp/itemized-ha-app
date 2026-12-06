## MODIFIED Requirements

### Requirement: Repository and in-App documentation
The repository SHALL document installation, Ingress access, Home Assistant authentication, `auth_mode`, `base_url` for durable QR labels, the optional port, and pairing with the `itemized-hass` integration (including a 1-click HACS repository link before the integration setup link), and the App SHALL ship documentation for the same topics in its Documentation tab.

#### Scenario: New user reads the repository README
- **WHEN** a user visits the repository
- **THEN** the README explains the one-click install, opening the App from the sidebar, the default Home Assistant sign-in, `local` mode, configuring `base_url`, the optional port, and pairing with `itemized-hass` using the 1-click HACS repository redirect (`https://my.home-assistant.io/redirect/hacs_repository/?owner=itemizedapp&repository=itemized-hass&category=integration`) before the `config_flow_start` link, automatic local-App detection, browser pairing, and manual token fallback

#### Scenario: Installed user reads App documentation
- **WHEN** a user opens the App Documentation tab
- **THEN** it explains Home Assistant sign-in and the first-admin bootstrap, switching to local login, that a rotated Ingress token requires local re-login, how the slug-derived label URL works, when to set a canonical `base_url`, how `itemized-hass` auto-detects the App and pairs via browser approval (with the internal `<slug-with-dashes>:8080` URL and manual API token documented as fallback), and how the optional published port behaves in each auth mode
