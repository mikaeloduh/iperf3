ARG IPERF3_VERSION=3.22.2
ARG IPERF3_SHA256=b9c1cc6c7e16152e0fff7921bd3a88d9d242c4670edf4df6ef815e89d9b260a4

FROM buildpack-deps:stable@sha256:9ee2912b56201d736f585ef31f2ded84cd003b072c500d771d754d02c7f66dcc AS source

WORKDIR /build
ARG IPERF3_VERSION
ARG IPERF3_SHA256
ADD --checksum=sha256:${IPERF3_SHA256} \
    https://github.com/esnet/iperf/releases/download/${IPERF3_VERSION}/iperf-${IPERF3_VERSION}.tar.gz \
    /tmp/iperf.tar.gz
RUN tar -xzf /tmp/iperf.tar.gz --strip-components=1

FROM source AS builder
RUN apt-get update && apt-get install -y --no-install-recommends libsctp-dev

RUN <<'EOF'
set -eu

# A directory gives each linker output its own map, even during parallel builds.
mkdir /maps
# Debian's static OpenSSL also links against zlib and zstd.
LDFLAGS="-Wl,-Map=/maps/" LIBS="$(pkg-config --static --libs openssl)" \
    ./configure --prefix=/usr --enable-static-bin --with-openssl=/usr
make -j"$(nproc)"
make check

make install-strip DESTDIR=/output
install -D /output/usr/bin/iperf3 /rootfs/usr/bin/iperf3
EOF

RUN <<'EOF'
#!/bin/bash
set -euo pipefail
# Each iperf3 stream needs a writable temporary file.
install -d -m 1777 /rootfs/tmp
licenses=/rootfs/usr/share/licenses
install -Dm644 LICENSE "$licenses/iperf3/LICENSE"
cp /usr/share/common-licenses/Apache-2.0 /usr/share/common-licenses/LGPL-2.1 "$licenses/"

# Only count extracted archive members. The project license covers libiperf.
awk -F'[(]' '/^[^[:space:]]+\.a\(/ && $1 !~ /(^|\/)libiperf\.a$/ {print $1}' /maps/iperf3.map |
    sort -u | xargs -r realpath -e | sort -u > archives
test -s archives
# Record the release providing these libraries, even though scratch has no OS.
. /etc/os-release
while read -r archive; do
    owner=$(dpkg-query -S "$archive")
    pkg=${owner%%:*}
    cp "/usr/share/doc/$pkg/copyright" "$licenses/$pkg.COPYRIGHT"
    dpkg-query -W -f='${source:Package}\t${source:Version}\t' "$pkg"
    printf '%s\t%s-%s\n' "${archive##*/}" "$ID" "$VERSION_ID"
done < archives > "$licenses/static-libs.tsv"
EOF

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
