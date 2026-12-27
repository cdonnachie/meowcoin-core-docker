# syntax=docker/dockerfile:1
#
# Meowcoin Core (meowcoind and meowcoin-cli) from a published release.
#
# The release's SHA256SUMS is signed, but the build does not fetch keys to check it. Instead
# the digest of each tarball is pinned here and checked against the downloaded bytes, so a
# replaced release asset fails the build instead of quietly producing a different node.
#
#   docker buildx build --platform linux/amd64,linux/arm64 .

ARG DEBIAN_IMAGE=debian:bookworm-slim

FROM ${DEBIAN_IMAGE} AS fetch
ARG TARGETARCH
ARG MEWC_RELEASE_BASE=https://github.com/Meowcoin-Foundation/Meowcoin/releases/download
ARG MEWC_VERSION=30.2.8
ARG MEWC_SHA256_AMD64=576de39fb7e83e63872611bff1188aa079353eb186a1677dc48857dc3b02be96
ARG MEWC_SHA256_ARM64=779e1e7b458ed52dd8b8b87b475313da48bdd40b6371f572682de111ec3cfb08

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /fetch
RUN set -eu; \
    case "${TARGETARCH}" in \
        amd64) host=x86_64-linux-gnu; want="${MEWC_SHA256_AMD64}" ;; \
        arm64) host=aarch64-linux-gnu; want="${MEWC_SHA256_ARM64}" ;; \
        *) echo "No Meowcoin release for ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    tarball="meowcoin-${MEWC_VERSION}-${host}.tar.gz"; \
    curl -fsSL -O "${MEWC_RELEASE_BASE}/v${MEWC_VERSION}/${tarball}"; \
    echo "${want}  ${tarball}" | sha256sum -c -; \
    tar -xzf "${tarball}"; \
    bin="$(dirname "$(find . -path '*/bin/meowcoind' -type f | head -n1)")"; \
    test -n "${bin}" || { echo "No meowcoind in ${tarball}" >&2; exit 1; }; \
    install -D -m 0755 "${bin}/meowcoind" /out/usr/local/bin/meowcoind; \
    install -D -m 0755 "${bin}/meowcoin-cli" /out/usr/local/bin/meowcoin-cli-bin

FROM ${DEBIAN_IMAGE}
ARG MEWC_VERSION
LABEL org.opencontainers.image.title="Meowcoin Core" \
      org.opencontainers.image.version="${MEWC_VERSION}" \
      org.opencontainers.image.source="https://github.com/cdonnachie/meowcoin-core-docker" \
      org.opencontainers.image.licenses="MIT"

RUN apt-get update \
 && apt-get install -y --no-install-recommends tini \
 && rm -rf /var/lib/apt/lists/*

COPY --from=fetch /out/ /
COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh
# meowcoin-cli is a wrapper that supplies -datadir; the real program is meowcoin-cli-bin.
COPY --chmod=0755 meowcoin-cli.sh /usr/local/bin/meowcoin-cli

ENV MEWC_DATA=/data/meowcoin \
    HOME=/data
# P2P and RPC
EXPOSE 8788 9766
USER 1000:1000
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
