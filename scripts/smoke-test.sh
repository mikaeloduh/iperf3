#!/bin/sh
set -eu

# With no argument, build from this checkout. Otherwise test a local image.
if [ "$#" -gt 1 ]; then
  echo "Usage: $0 [image]" >&2
  exit 2
fi
if [ "$#" -eq 1 ]; then
  image=$(docker image inspect --format '{{.Id}}' -- "$1")
else
  repo_dir=$(cd "$(dirname "$0")/.." && pwd)
  image=$(docker build --quiet "$repo_dir")
fi

user=$(docker image inspect --format '{{.Config.User}}' "$image")
if [ "$user" != '1000:1000' ]; then
  echo "Unexpected image user: $user" >&2
  exit 1
fi
version=$(docker run --rm "$image" --version)
printf '%s\n' "$version"
expected=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.version"}}' "$image")
if [ "$(printf '%s\n' "$version" | awk 'NR == 1 { print $2 }')" != "$expected" ]; then
  echo "Expected iperf version $expected" >&2
  exit 1
fi
if ! printf '%s\n' "$version" | grep -q 'authentication'; then
  echo 'Missing OpenSSL authentication support' >&2
  exit 1
fi

# Use a dedicated Docker network so parallel runs can share the server alias.
host=iperf3-server
network=$(docker network create "iperf3-smoke-$$")
server=

# Dump server logs on failure and remove the server before its network.
cleanup() {
  status=$?
  if [ -n "$server" ]; then
    if [ "$status" -ne 0 ]; then
      docker logs "$server" >&2 || true
    fi
    docker rm -f "$server" >/dev/null || true
  fi
  docker network rm "$network" >/dev/null || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# A TTY flushes the readiness line while exercising the image's default CMD.
server=$(docker run -dt --network "$network" --network-alias "$host" "$image")

# Detached startup returns before iperf3 is ready to accept connections.
attempts=0
until docker logs "$server" 2>&1 | grep -q 'Server listening on'; do
  attempts=$((attempts + 1))
  if [ "$attempts" -ge 30 ]; then
    echo 'iperf3 server did not become ready' >&2
    exit 1
  fi
  sleep 1
done

docker run --rm --network "$network" "$image" -k 1 -c "$host"
docker run --rm --network "$network" "$image" -k 1 -c "$host" -R
docker run --rm --network "$network" "$image" -t 1 -c "$host" -u
