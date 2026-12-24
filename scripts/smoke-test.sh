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

server=$(docker run -d --network "$network" --network-alias "$host" "$image" -s --forceflush)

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

# The image entrypoint runs iperf3. Limit the TCP test to one data block.
docker run --rm --network "$network" "$image" -k 1 -c "$host"
