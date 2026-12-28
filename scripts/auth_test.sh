#!/bin/bash
source "$(dirname "$0")/iperf-docker.bash"

# Upstream generates the keys and credentials and supplies both sides' arguments.
collect <<'BASH'
mkdir auth
cd auth
function ./src/iperf3 {
    if [[ $1 == -s ]]; then
        printf '%s\0' "$#" "$@" > ../server
    else
        expected=accept
        [[ $IPERF3_PASSWORD == "$S_PASSWD" ]] || expected=reject
        printf '%s\0' "$#" "$@" "$expected" "$IPERF3_PASSWORD" >> ../clients
    fi
}
# The background invocation only records arguments. Wait for it to finish.
pkill() { wait "$!"; }
exec 3>/dev/null
BASH_XTRACEFD=3
source /build/auth_test.sh
chmod 644 ./*
BASH

mounts=(-v "$work/auth:/auth:ro" -w /auth)
read_args < "$work/server"
start_server "${args[@]}"
checked=0
while read_args; do
    IFS= read -r -d '' outcome
    IFS= read -r -d '' IPERF3_PASSWORD
    expected=''
    if [[ $outcome == reject ]]; then
        expected='test authorization failed|control socket has closed unexpectedly'
    fi
    IPERF3_PASSWORD=$IPERF3_PASSWORD run_client "$expected" -e IPERF3_PASSWORD
    ((++checked))
done < "$work/clients"
echo "auth_test.sh checked $checked cases"
(( checked > 0 ))
