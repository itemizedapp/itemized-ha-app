# Changelog

All notable changes to the Itemized Home Assistant App are documented here.

This project follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/). The App version tracks the packaged upstream [itemized](https://github.com/itemizedapp/itemized) release.

## [1.27.1] - 2027-01-01

1.27.1 fixes default measurement unit handling for products with variable measurements across item entry, variant editing, and shopping workflows. New and unmeasured variants, inline measurement inputs in **Add Item**, **Scan**, and **Shopping**, and multi-item Shopping review queue transitions now pre-fill the product's default unit automatically, while **Product Detail** displays a **Default Unit** tile and toggling variable measurements on clears hidden values without dropping an explicitly chosen unit on save.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action is required.

### Upstream

- Packages itemized [1.27.1](https://github.com/itemizedapp/itemized/releases/tag/v1.27.1).

## [1.27.0] - 2026-12-31

1.27.0 streamlines the **Scan** modal by consolidating top-level scanning workflows into four underline tabs (**Purchase**, **Consume**, **Transfer**, and **Audit**) and folding **Open** and partial-stock level updates together under **Consume**. Scanning an unopened item QR code in **Open** continues to open it in one step with **Undo**, while scanning an already-opened tracked item—or a tracked product or location—lets you adjust its remaining percentage right from the scanner or enable partial stock tracking in one tap. Saved legacy `open` scan preferences migrate automatically to **Consume**.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action is required.

### Upstream

- Packages itemized [1.27.0](https://github.com/itemizedapp/itemized/releases/tag/v1.27.0).

## [1.26.0] - 2026-12-29

1.26.0 adds defense-in-depth security hardening for Web Push egress, HTTP security headers, and reverse-proxy IP trust. Outbound Web Push requests now enforce strict public HTTPS validation, DNS-rebinding-safe dialing, redirect refusal, and RFC 6598/IANA special-purpose IP blocking while respecting configured `HTTPS_PROXY`/`HTTP_PROXY` proxies, and the server now sends baseline security headers and a SPA Content Security Policy. This release also wraps inventory mutations in atomic SQLite transactions to prevent concurrent double-actions, refines responsive navigation and table breakpoints so tables no longer clip beside the sidebar, and fixes the bulk **Consume All** confirmation dialog staying open after completion.

### Upgrade notes

- **New optional `TRUSTED_PROXIES` environment variable.** Adds optional `TRUSTED_PROXIES` (comma-separated IP/CIDR list) for verifying reverse-proxy peers and peeling multi-hop `X-Forwarded-For` chains. Existing single-proxy `TRUST_PROXY=true` setups continue to work without changes (now trusting forwarding headers only from private/loopback peers using the rightmost valid hop); multi-hop setups (e.g., Cloudflare behind Caddy/nginx) should set `TRUSTED_PROXIES`.
- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **Home Assistant App compatibility preserved.** New baseline security headers (`X-Frame-Options: SAMEORIGIN`, `Content-Security-Policy` with `frame-ancestors 'self'`) and `TRUST_PROXY` hardening preserve Home Assistant Ingress and barcode scanning with no changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `BASE_URL`, `/up`, or `/data/itemized.db`; no wrapper action is required.

### Upstream

- Packages itemized [1.26.0](https://github.com/itemizedapp/itemized/releases/tag/v1.26.0).

## [1.25.0] - 2026-12-28

1.25.0 improves multi-location inventory workflows and visual clarity across the app. Products and Quick Search now show per-location stock breakdowns, and filtering by a location scopes stock counts, due dates, sorting, and quick/bulk stock actions to that location and its sub-locations while keeping shopping-list alerts household-wide. Hierarchy paths also render dimmed parent prefixes consistently across every surface, and the updates worker reports rolling daily active users plus 2-day new/dropped counts.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action is required.

### Upstream

- Packages itemized [1.25.0](https://github.com/itemizedapp/itemized/releases/tag/v1.25.0).

## [1.24.0] - 2026-12-27

1.24.0 adds bulk product editing, opt-in partial stock tracking with depletion forecasting, and independent per-digest notification schedules. Households can now update shared product settings in one action, forecast when staples will run out and add them to the shopping list automatically, and choose separate send times and weekdays for the Expiring & Overdue Items and Shopping List push digests.

### Upgrade notes

- Adds SQLite migration `029_partial_stock_tracking.sql` with defaulted/nullable partial-stock columns on `products` and `items`; partial stock tracking is opt-in and disabled by default.
- Applies SQLite migration `028_per_digest_schedules.sql`, preserving each user's existing `digest_time` for both digests with all 7 days enabled; `/api/notifications/preferences` replaces `digest_time` with `expiration_digest_time`, `shopping_list_digest_time`, `expiration_days`, and `shopping_list_days`.
- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action is required.

### Upstream

- Packages itemized [1.24.0](https://github.com/itemizedapp/itemized/releases/tag/v1.24.0).

## [1.23.0] - 2026-12-26

1.23.0 expands itemized's international support to 18 languages, adds five new household currencies (`PLN`, `CZK`, `CNY`, `TWD`, and `TRY`), and polishes locale-aware number, currency, sorting, and timestamp formatting across the app. It also streamlines daily workflows by automatically hiding fulfilled in-cart items from the Shopping **List** tab and routing printed QR code scans directly to the corresponding Product or Location page.

### Upgrade notes

- `DEFAULT_LANGUAGE` now accepts the 13 newly added locale codes (`it`, `pt-BR`, `pl`, `sv`, `nb`, `da`, `fi`, `cs`, `ja`, `zh-CN`, `zh-TW`, `ko`, `tr`) and common regional/script aliases in addition to `auto`, `en`, `de`, `fr`, `es`, and `nl`; existing configurations require no changes.
- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action is required.

### Upstream

- Packages itemized [1.23.0](https://github.com/itemizedapp/itemized/releases/tag/v1.23.0).

## [1.22.0] - 2026-12-24

1.22.0 focuses on label printing controls. Administrators can now choose the default label print mode for new products, and label printers support 0°, 90°, 180°, or 270° rotation with a matching Live Preview. Households with multiple printers can set a household and per-user default printer so each print job goes to a single resolved device instead of broadcasting to every enabled printer.

### Upgrade notes

- Applies SQLite migration `027_user_default_printer.sql` to add nullable `users.default_printer_id`. Households with multiple enabled printers now route each print to one resolved printer (personal default, then household default, then the first enabled printer) instead of printing to every enabled printer.
- Applies automatic SQLite migration `026_printer_rotation.sql`, defaulting all existing printers to `0°`; no manual steps required.
- No Home Assistant App contract or configuration changes; existing ingress, proxy, and `/data/itemized.db` setups continue to work as-is.

### Upstream

- Packages itemized [1.22.0](https://github.com/itemizedapp/itemized/releases/tag/v1.22.0).

## [1.21.0] - 2026-12-24

1.21.0 upgrades search and inventory workflows. Quick Search now matches product variant names and accepts scanned label QR codes, retail barcodes, and optional camera input, while inventory lists gain a one-tap **Quick Open** action for the next unopened unit. Administrators can configure custom OIDC scopes and map an OIDC group claim to the Admin role, standalone instances check for updates immediately after upgrading, and Quick Search now has a single clear/dismiss button.

### Upgrade notes

- Adds optional `OIDC_SCOPES`, `OIDC_GROUPS_CLAIM`, and `OIDC_ADMIN_GROUP` environment variables (also configurable under Settings → Users & SSO); disabled by default so existing OIDC setups require no changes.
- **No manual migration steps or new database schema changes.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; OIDC settings (including the new options) remain disabled in Home Assistant mode, and no wrapper action is required.

### Upstream

- Packages itemized [1.21.0](https://github.com/itemizedapp/itemized/releases/tag/v1.21.0).

## [1.20.2] - 2026-12-23

1.20.2 adds controls for keeping a shared instance's **Household Language** aligned with browser auto-detection. Demo Mode now locks **Household Language** so visitors cannot change the shared language for others while retaining per-browser preview under **Account → Language**, and operators can set `DEFAULT_LANGUAGE=auto` to lock the setting to **Auto (Browser language)**. Existing configurations require no changes and there are no database migrations.

### Upgrade notes

- `DEFAULT_LANGUAGE` now accepts `auto` (case-insensitive) in addition to `en`, `de`, `fr`, `es`, and `nl`; existing configurations require no changes.
- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.20.2](https://github.com/itemizedapp/itemized/releases/tag/v1.20.2).

## [1.20.1] - 2026-12-23

1.20.1 improves non-English and locale-aware shopping workflows. Barcode lookups, LLM product naming, bulk reclassification, and receipt parsing now follow your **Household Language**, including European comma decimals and common German, French, Spanish, and Dutch unit abbreviations. Price, measurement, math expression, and numeric custom field inputs accept both `.` and `,` decimal separators and display values using your active UI language. There are no database migrations or new required configuration.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.20.1](https://github.com/itemizedapp/itemized/releases/tag/v1.20.1).

## [1.20.0] - 2026-12-23

1.20.0 adds UI internationalization for English, German, French, Spanish, and Dutch, with per-user language selection, an instance-wide default language, and locale-aware number, currency, date, and time formatting. It includes an automatic additive SQLite migration and an optional `DEFAULT_LANGUAGE` environment variable; existing deployments require no manual changes. If you'd like to see it in another language, please open a GitHub issue to request the language and I'll get it implemented in one of our next releases.

### Upgrade notes

- Runs automatic additive SQLite migration `024_user_language.sql` (`users.language TEXT NOT NULL DEFAULT ''`); existing users default to inheriting the instance or browser language, so no manual migration steps are required.
- Adds optional authoritative `DEFAULT_LANGUAGE` environment variable (supported values: `en`, `de`, `fr`, `es`, `nl`); when set, it overrides the Default Language setting saved in the Admin UI.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.20.0](https://github.com/itemizedapp/itemized/releases/tag/v1.20.0).

## [1.19.1] - 2026-12-22

1.19.1 is a mobile UI patch that keeps modal bottom-sheet footers and controls clear of the iOS home indicator across the app's shared sheets and the Contextual Help drawer. There are no database migrations or new required configuration.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.19.1](https://github.com/itemizedapp/itemized/releases/tag/v1.19.1).

## [1.19.0] - 2026-12-22

1.19.0 makes inventory organization more flexible: categories can now define default storage locations that inherit down subcategories and auto-fill new products across the app, and any product can opt out of due-date tracking without losing its saved rules. It also adds a hardware barcode scanner workflow with a device-local scanner camera preference, focus handling for USB/Bluetooth scanners, and sticky confirmation footers across scan and cart flows. Two additive SQLite migrations run automatically on upgrade.

### Upgrade notes

- Runs automatic SQLite migration `024_category_default_location.sql` to add nullable `default_location_id` to `categories`; existing categories and products require no manual changes.
- Adds SQLite migration `025_disable_due_date.sql` (`products.disable_due_date INTEGER NOT NULL DEFAULT 0`); existing products keep due-date tracking enabled with no manual steps required.
- **No new or changed environment variables.** **No Home Assistant App impact.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.19.0](https://github.com/itemizedapp/itemized/releases/tag/v1.19.0).

## [1.18.0] - 2026-12-22

1.18.0 is a UI polish release focused on faster editing and a more consistent experience across desktop and mobile. You can now drag-and-drop to reorder category custom fields, Store Layout categories, and Label Designer cells, Categories and Locations pages share the app's toolbar filters, modal dialogs, and action menus, and all custom confirmation prompts now use a unified dark-mode-friendly modal. Mobile item cards on product detail also match inventory lists. There are no database migrations or new required configuration.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.18.0](https://github.com/itemizedapp/itemized/releases/tag/v1.18.0).

## [1.17.1] - 2026-12-20

1.17.1 adds privacy-respecting update checks for standalone instances, showing an admin-only update indicator in the sidebar and an **Updates & Version** card in **Settings → Admin → General** backed by an open-source Cloudflare Worker (`workers/updates/`). Update checks are optional and can be disabled with the new `DISABLE_UPDATE_CHECK=true` environment variable; existing setups require no migration or manual changes.

### Upgrade notes

- Adds optional `DISABLE_UPDATE_CHECK=true` environment variable to disable update checks and lock the Admin UI toggle; existing setups require no migration or manual changes.
- **Home Assistant App impact.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; the container image adds a marker file used to detect Docker installs automatically, and no wrapper action is required.

### Upstream

- Packages itemized [1.17.1](https://github.com/itemizedapp/itemized/releases/tag/v1.17.1).

## [1.17.0] - 2026-12-19

1.17.0 adds single-photo **Image** custom fields with client-side downscaling, variant overrides, thumbnails with a zoom lightbox, and masked click-to-reveal display, and introduces per-item measurements so weighed or measured purchases (such as `1.44 lb` at `$1.99/lb`) can be recorded and tracked across Inventory, Shopping Mode, and receipt matching. Product Detail and the Locations, Categories, and Stores screens now use calmer responsive layouts built on a shared action menu. Two additive SQLite migrations run automatically, and uploaded images are stored beside `itemized.db` (or at `MEDIA_PATH`), with new optional `MEDIA_PATH` and `MEDIA_MAX_FILE_SIZE` environment variables.

### Upgrade notes

- Runs a non-destructive SQLite schema migration adding image metadata and references; adds optional `MEDIA_PATH` and `MEDIA_MAX_FILE_SIZE` environment variables (defaults keep image storage beside `itemized.db`); operators who back up raw `itemized.db` files must also back up `MEDIA_PATH`.
- Adds an automatic additive SQLite migration for `use_item_measurements` on products and nullable per-item measurement columns on items and shopping cart entries; existing data requires no manual changes.
- **Home Assistant App impact.** The container image now sets `MEDIA_PATH=/data/media` and the entrypoint creates and chowns that directory inside the existing `/data` volume, so custom field images work in Home Assistant with no wrapper action required and are included in `/data` backups. No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`.

### Upstream

- Packages itemized [1.17.0](https://github.com/itemizedapp/itemized/releases/tag/v1.17.0).

## [1.16.0] - 2026-12-19

1.16.0 introduces category-scoped custom fields for products, variants, and items, with required-field enforcement, masked sensitive values, and enriched `/api/items` responses that now include variant details, notes, resolved custom fields, and consumption-date filters. Product-scoped custom fields are available while creating products, adding items, and reviewing carts, and populated values now appear inside the Product detail Metadata Summary card. Personal API Tokens can list custom-field definitions but cannot modify them or reveal sensitive values. Two additive SQLite migrations run automatically on upgrade, and this release has no new required configuration.

### Upgrade notes

- Adds additive SQLite migrations `020_category_custom_fields.sql` (creating `category_custom_fields`, `product_custom_field_values`, `variant_custom_field_values`, and `item_custom_field_values`) and `021_category_custom_field_required.sql` (adding `required` default `0`); existing databases upgrade automatically with no backfill required.
- **No new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.16.0](https://github.com/itemizedapp/itemized/releases/tag/v1.16.0).

## [1.15.0] - 2026-12-18

1.15.0 brings rich price tracking to product detail pages: interactive `3M | 1Y | All` price history charts, unit-anchored shrinkflation trends and deal badges, cross-system unit conversion, and per-store price comparisons. Unit prices now normalize to each product's default measurement unit, and Demo Mode seeds three sample stores with over a year of realistic multi-size purchase history. This release has no database migrations or new required configuration.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.15.0](https://github.com/itemizedapp/itemized/releases/tag/v1.15.0).

## [1.14.1] - 2026-12-17

This patch release improves receipt matching for item-level discounts and Costco `/<sku>` instant savings, renames the in-app documentation view to **User Guide** while keeping contextual **Help** one tap away, and puts **Put Away Immediately** first in the **Scan → Purchase** destination toggle. No database migrations or new required configuration are included.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.14.1](https://github.com/itemizedapp/itemized/releases/tag/v1.14.1).

## [1.14.0] - 2026-12-16

1.14.0 unifies Quick Search so it opens in one tap from the mobile header or via `Cmd+K` / `Ctrl+K` / `/` on desktop, adds an opt-in **Also set as default location** toggle to Put Away and immediate Purchase, and clarifies **Item Price** vs. **Unit Price** terminology across purchase, cart, and item edit forms. The included migration renames the cart's item price column automatically, and REST API consumers should note the field renames described below.

### Upgrade notes

- SQLite migration `019_rename_item_price_cents.sql` automatically renames `shopping_cart_items.unit_price_cents` to `item_price_cents` with no data loss. REST API breaking changes: shopping cart and receipt matching/apply payloads rename `unit_price_cents` to `item_price_cents`, and `ShoppingCheaperStore.compared_by` renames `"package_price"` to `"item_price"`.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.
- **No new required environment variables.** Pull the new image or replace the binary and restart.

### Upstream

- Packages itemized [1.14.0](https://github.com/itemizedapp/itemized/releases/tag/v1.14.0).

## [1.13.0] - 2026-12-14

1.13.0 adds count-based package measurements so you can record piece-count sizes such as `12 ct` eggs or `36 ct` pods, then compare normalized per-count unit prices and cross-store deal hints. `Scan → Purchase` now offers one-tap shortcuts for recent barcode-less products like leftovers and produce, and Demo Mode includes a new `Leftovers` product that shows custom per-item names. Product data upgrades automatically through the additive `018_count_measurement` migration; no manual steps are required.

### Upgrade notes

- Adds the additive SQLite migration `018_count_measurement.sql`, which adds nullable `count_value` and `count_unit` columns to `products` and `variants`; existing data and measurements are unaffected.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.
- **No new required environment variables.** Pull the new image or replace the binary and restart.

### Upstream

- Packages itemized [1.13.0](https://github.com/itemizedapp/itemized/releases/tag/v1.13.0).

## [1.12.0] - 2026-12-13

1.12.0 streamlines shopping-mode Put Away and hardens Consume All. Put Away now lists committed items in first-printed barcode order, adds a **Default Location** action so you can clear default-location items individually, and keeps freezer expiration dates consistent when you set or change locations. Consume All now performs its updates, counts, and undo snapshot inside a single transaction so results stay correct under concurrent edits. This release has no database migrations or new required configuration.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.
- **No Home Assistant App contract changes.** No changes to `AUTH_MODE`, `HA_APP_SLUG`, `HA_TRUSTED_PROXIES`, `TRUST_INGRESS_HEADER`, `TRUST_PROXY`, `BASE_URL`, `/up`, Ingress behavior, or `/data/itemized.db`; no wrapper action required.

### Upstream

- Packages itemized [1.12.0](https://github.com/itemizedapp/itemized/releases/tag/v1.12.0).

## [1.11.1] - 2026-12-13

1.11.1 adds a **Consume All** bulk action so you can clear out every unconsumed unit of the selected products in one step, complete with a confirmation summary and full batch **Undo**. The bulk action bars on product list and product detail views are now unified with consistent menus, icons, mobile sheets, and floating error toasts. This release has no database migrations or new required configuration.

### Upgrade notes

- **No manual migration steps or new required environment variables.** Pull the new image or replace the binary and restart.

### Upstream

- Packages itemized [1.11.1](https://github.com/itemizedapp/itemized/releases/tag/v1.11.1).

## [1.11.0] - 2026-12-12

Wrapper image rebuilt against itemized 1.11.0.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.11.0

## [1.10.0] - 2026-12-12

Wrapper image rebuilt against itemized 1.10.0.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.10.0

## [1.9.0] - 2026-12-11

Wrapper image rebuilt against itemized 1.9.0.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.9.0

## [1.8.0] - 2026-12-09

Wrapper image rebuilt against itemized 1.8.0.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.8.0

## [1.7.1] - 2026-12-08

Wrapper image rebuilt against itemized 1.7.1.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.7.1

## [1.7.0] - 2026-12-07

Wrapper image rebuilt against itemized 1.7.0.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.7.0

## [1.6.3] - 2026-12-06

Wrapper image rebuilt against itemized 1.6.3.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.6.3

## [1.6.2] - 2026-12-06

Wrapper image rebuilt against itemized 1.6.2.

- Upstream release: https://github.com/itemizedapp/itemized/releases/tag/v1.6.2

## [1.6.1] - 2026-12-05

Wrapper image rebuilt against itemized 1.6.1.

### Added

- Home Assistant authentication mode, defaulting to `auth_mode: home_assistant`: Home Assistant users are signed in from Supervisor headers, with no separate itemized setup.
- Stable `/app/<slug>` QR label URLs so printed labels do not depend on rotating Ingress tokens.
- Advanced `base_url` override for canonical LAN or Nabu Casa/HTTPS label URLs.

### Changed

- Existing installs switch to `auth_mode: home_assistant` on upgrade; set `auth_mode: local` to restore itemized login. Data in `/data` is preserved.
- The optional published port now serves Bearer-token API clients in Home Assistant mode; use the sidebar for the UI.

### Fixed

- Fresh installs no longer fail with `Invalid configuration: expected a URL`; the optional `base_url` no longer has an empty-string default.

### Upstream

- Packages itemized [1.6.1](https://github.com/itemizedapp/itemized/releases/tag/v1.6.1).

## [1.6.0] - 2026-12-05

Initial release.

### Added

- One-click Home Assistant App repository with a sidebar Ingress panel.
- Thin multi-arch wrapper image for `linux/amd64` and `linux/arm64` built from `ghcr.io/itemizedapp/itemized:1.6.0`.
- Optional `base_url` for durable printed QR labels and `trust_proxy` for reverse-proxy deployments.
- Optional `8080/tcp` port for LAN access, QR scanning, and external API clients.
- Persistent SQLite storage at `/data/itemized.db`.
- Launcher tests and a Docker smoke test for the health endpoint, Ingress base path, and database persistence.

### Upstream

- Packages itemized [1.6.0](https://github.com/itemizedapp/itemized/releases/tag/v1.6.0).
