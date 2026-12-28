#!/bin/bash
set -euo pipefail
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
    owner=${owner%%: *}
    pkg=${owner%%:*}
    cp "/usr/share/doc/$pkg/copyright" "$licenses/$pkg.COPYRIGHT"
    dpkg-query -W -f='${source:Package}\t${source:Version}\t' "$owner"
    printf '%s\t%s-%s\n' "${archive##*/}" "$ID" "$VERSION_ID"
done < archives > "$licenses/static-libs.tsv"
