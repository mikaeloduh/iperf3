ARG IPERF3_VERSION=3.22.2
ARG IPERF3_SHA256=b9c1cc6c7e16152e0fff7921bd3a88d9d242c4670edf4df6ef815e89d9b260a4

FROM --platform=$BUILDPLATFORM tonistiigi/xx:1.10.0@sha256:40fe21f44bb8cddf1eb1226db190d0a984118f62ee02a91b77d99448d28264a6 AS xx
FROM --platform=$BUILDPLATFORM buildpack-deps:stable@sha256:9ee2912b56201d736f585ef31f2ded84cd003b072c500d771d754d02c7f66dcc AS base

FROM base AS source
WORKDIR /build
ARG IPERF3_VERSION
ARG IPERF3_SHA256
ADD --checksum=sha256:${IPERF3_SHA256} \
    https://github.com/esnet/iperf/releases/download/${IPERF3_VERSION}/iperf-${IPERF3_VERSION}.tar.gz \
    /tmp/iperf.tar.gz
RUN tar -xzf /tmp/iperf.tar.gz --strip-components=1

FROM base AS builder
COPY --from=xx / /
ARG TARGETPLATFORM
RUN xx-apt-get install -y --no-install-recommends \
    binutils gcc libc6-dev libssl-dev libsctp-dev zlib1g-dev libzstd-dev

WORKDIR /build
COPY --from=source /build/ ./
RUN --mount=source=docker/build.sh,target=/build.sh sh /build.sh
RUN --mount=source=docker/licenses.sh,target=/licenses.sh bash /licenses.sh

FROM scratch
ARG IPERF3_VERSION
LABEL maintainer="mikaeloduh" \
      org.opencontainers.image.description="Statically linked iperf3 built from ESnet source" \
      org.opencontainers.image.source="https://github.com/mikaeloduh/iperf3" \
      org.opencontainers.image.version="${IPERF3_VERSION}" \
      org.opencontainers.image.licenses="BSD-3-Clause-LBNL"

COPY --from=builder /rootfs/ /
USER 1000:1000
EXPOSE 5201/tcp 5201/udp
ENTRYPOINT ["/usr/bin/iperf3"]
CMD ["-s"]
