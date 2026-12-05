#!/bin/sh
# Prints the launcher contract as KEY=value lines. Used as ITEMIZED_EXEC in
# tests so the launcher can be exercised without starting itemized.
printf 'PORT=%s\n' "${PORT-__UNSET__}"
printf 'DB_PATH=%s\n' "${DB_PATH-__UNSET__}"
printf 'TRUST_INGRESS_HEADER=%s\n' "${TRUST_INGRESS_HEADER-__UNSET__}"
printf 'TRUST_PROXY=%s\n' "${TRUST_PROXY-__UNSET__}"
printf 'AUTH_MODE=%s\n' "${AUTH_MODE-__UNSET__}"
printf 'HA_APP_SLUG=%s\n' "${HA_APP_SLUG-__UNSET__}"
printf 'BASE_URL=%s\n' "${BASE_URL-__UNSET__}"
