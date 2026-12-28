#!/bin/sh
set -eu

host=$(xx-info triple)
export PKG_CONFIG_LIBDIR="/usr/lib/$host/pkgconfig"

# Give each linker output its own map, even during parallel builds.
mkdir /maps
# Debian's static OpenSSL also links against zlib and zstd.
LDFLAGS="-Wl,-Map=/maps/" LIBS="$(pkg-config --static --libs openssl)" \
    ./configure \
        --build="$(gcc -dumpmachine)" \
        --host="$host" \
        --prefix=/usr \
        --enable-static-bin \
        --with-openssl=/usr
make -j"$(nproc)"
make check

make install-strip DESTDIR=/output
install -D /output/usr/bin/iperf3 /rootfs/usr/bin/iperf3
xx-verify --static /rootfs/usr/bin/iperf3

# Each iperf3 stream needs a writable temporary file.
install -d -m 1777 /rootfs/tmp
