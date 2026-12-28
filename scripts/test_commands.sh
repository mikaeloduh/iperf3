#!/bin/bash
source "$(dirname "$0")/iperf-docker.bash"

# Let the unmodified upstream script expand its own command lines.
collect <<'BASH'
function ./src/iperf3 {
    case " $* " in
        *' -6 '*) grep -qsw lo /proc/net/if_inet6 || { echo 'SKIP no IPv6 loopback'; return; } ;;
        *' --sctp '*) grep -qw SCTP /proc/net/protocols || { echo 'SKIP no kernel SCTP'; return; } ;;
        *' -A 2/2 '*) taskset -c 2 true || { echo 'SKIP CPU 2 unavailable'; return; } ;;
        *' -w 8M '*)
            # Linux doubles the socket buffer after applying the kernel limit.
            if (( $(</proc/sys/net/core/wmem_max) < 4194304 || $(</proc/sys/net/core/rmem_max) < 4194304 )); then
                echo 'SKIP kernel socket buffer limit'
                return
            fi ;;
    esac
    printf '%s\0' "$#" "$@" >> commands
}
exec 3>/dev/null
BASH_XTRACEFD=3
source /build/test_commands.sh localhost
BASH

start_server
checked=0
while read_args; do
    expected=''
    case " ${args[*]} " in
        *' -n '*' -t '*) expected='only one test end condition' ;;
    esac
    run_client "$expected"
    ((++checked))
done < "$work/commands"
echo "test_commands.sh checked $checked cases"
(( checked > 0 ))
