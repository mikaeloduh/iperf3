ARG IPERF3_VERSION=3.22.2
ARG IPERF3_SHA256=b9c1cc6c7e16152e0fff7921bd3a88d9d242c4670edf4df6ef815e89d9b260a4

FROM gcc:15@sha256:3a120d6c620cdd4d7d7a1e431383f78b33ceba3750b181343309219504f12bab AS builder

WORKDIR /build
ARG IPERF3_VERSION
ARG IPERF3_SHA256
ADD --checksum=sha256:${IPERF3_SHA256} \
    https://github.com/esnet/iperf/releases/download/${IPERF3_VERSION}/iperf-${IPERF3_VERSION}.tar.gz \
    /tmp/iperf.tar.gz

RUN tar -xzf /tmp/iperf.tar.gz --strip-components=1 \
    && LIBS="$(pkg-config --static --libs openssl)" \
    && ./configure --enable-static-bin --disable-shared --without-sctp --with-openssl=/usr LIBS="$LIBS" \
    && make -j"$(nproc)" -C src iperf3 \
    && strip src/iperf3 \
    && readelf -l -d src/iperf3 > elf.txt \
    && ! grep -E 'INTERP|NEEDED' elf.txt

# iperf3 creates a temporary file for each data stream.
RUN mkdir -p /rootfs/etc /rootfs/usr/bin /rootfs/usr/share/licenses/iperf3 \
    && mkdir -m 1777 /rootfs/tmp \
    && echo 'iperfuser:x:1000:1000::/:/sbin/nologin' > /rootfs/etc/passwd \
    && echo 'iperfuser:x:1000:' > /rootfs/etc/group \
    && cp src/iperf3 /rootfs/usr/bin/ \
    && cp LICENSE /rootfs/usr/share/licenses/iperf3/ \
    && cp /usr/share/common-licenses/Apache-2.0 /usr/share/common-licenses/LGPL-2.1 /rootfs/usr/share/licenses/ \
    && for pkg in libc6 libssl-dev zlib1g-dev libzstd-dev; do \
        cp "/usr/share/doc/$pkg/copyright" "/rootfs/usr/share/licenses/$pkg.COPYRIGHT" || exit 1; \
    done

FROM scratch
ARG IPERF3_VERSION
LABEL maintainer="mikaeloduh"
LABEL description="Statically linked iperf3 built from ESnet source"
LABEL org.opencontainers.image.version="${IPERF3_VERSION}"

COPY --from=builder /rootfs/ /
USER 1000:1000

EXPOSE 5201/tcp 5201/udp

ENTRYPOINT ["/usr/bin/iperf3"]
CMD ["-s"]
