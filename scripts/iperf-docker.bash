# Shared Docker plumbing for the two upstream suites.
set -eo pipefail
cd "$(dirname "$0")/.."
image=$(docker image inspect -f '{{.Id}}' "${1:?Pass the final iperf3 image}")
version=$(docker image inspect -f '{{index .Config.Labels "org.opencontainers.image.version"}}' "$image")
if [[ $version != "$(sed -n 's/^ARG IPERF3_VERSION=//p' Dockerfile)" ]]; then
    echo "Image version $version does not match the Dockerfile" >&2
    exit 1
fi

# Keep the source container separate from the image under test and the Docker socket.
source_image="local-test:source-$version-$(docker image inspect -f '{{.Architecture}}' "$image")"
env -u DOCKER_DEFAULT_PLATFORM docker buildx build --load --target source -t "$source_image" .
work=$(mktemp -d)
cleanup() {
    if [[ -n $server ]]; then
        docker rm -f "$server" >/dev/null || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
server=
mounts=()

collect() {
    env -u DOCKER_DEFAULT_PLATFORM docker run --rm -i --network none --user "$(id -u):$(id -g)" \
        -v "$work:/cases" -w /cases "$source_image" bash -es
}

start_server() {
    server=$(docker run -dt --network none "${mounts[@]}" "$image" "$@")
    for attempt in {1..100}; do
        docker logs "$server" 2>&1 | grep -q 'Server listening on' && return 0
        sleep .1
    done
    docker logs "$server" >&2
    return 1
}

# NUL-delimited arguments preserve quoting without evaluating upstream code on the host.
read_args() {
    local count arg
    IFS= read -r -d '' count || return 1
    [[ $count =~ ^[1-9][0-9]*$ ]] || exit 1
    args=()
    while (( count-- > 0 )); do
        IFS= read -r -d '' arg || exit 1
        args+=("$arg")
    done
}

run_client() {
    local expected=$1 status=0 output
    shift
    echo "Testing ${args[*]}"
    output=$(docker run --rm --network "container:$server" "${mounts[@]}" "$@" \
        "$image" "${args[@]}" 2>&1) || status=$?
    if [[ -n $expected ]]; then
        if (( status == 1 )) && [[ $output =~ $expected ]]; then return 0; fi
    elif (( status == 0 )); then
        return 0
    fi
    echo "Unexpected exit $status. Expected ${expected:-success}" >&2
    printf '%s\n' "$output" >&2
    docker logs --tail 10 "$server" >&2
    return 1
}
