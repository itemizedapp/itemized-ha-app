ARG BUILD_FROM=ghcr.io/itemizedapp/itemized:1.6.0
# hadolint ignore=DL3006
FROM ${BUILD_FROM}

LABEL org.opencontainers.image.title="Itemized Home Assistant App" \
      org.opencontainers.image.description="Home Assistant App wrapper for the itemized household inventory server" \
      org.opencontainers.image.source="https://github.com/itemizedapp/itemized-ha-app" \
      org.opencontainers.image.licenses="MIT"

# hadolint ignore=DL3018
RUN apk add --no-cache curl jq

COPY --chmod=0755 rootfs/usr/local/bin/run.sh /usr/local/bin/run.sh

ENV PORT=8080 \
    DB_PATH=/data/itemized.db \
    TRUST_INGRESS_HEADER=true

ENTRYPOINT ["/usr/local/bin/run.sh"]
