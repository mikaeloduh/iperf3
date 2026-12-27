# iperf3

[![GitHub Workflow Status](https://img.shields.io/github/actions/workflow/status/mikaeloduh/iperf3/cicd.yml?branch=master&label=Build&logo=github)](https://github.com/mikaeloduh/iperf3/actions)
[![Trivy Scan](https://img.shields.io/github/actions/workflow/status/mikaeloduh/iperf3/cicd.yml?branch=master&label=Trivy%20Scan&logo=trivy)](https://github.com/mikaeloduh/iperf3/actions/workflows/cicd.yml)
[![Docker Image Version](https://img.shields.io/docker/v/mikaeloduh/iperf3?sort=date&logo=docker)](https://hub.docker.com/r/mikaeloduh/iperf3/tags)
[![Signed with Sigstore](https://img.shields.io/badge/sigstore-signed-purple?logo=sigstore)](https://sigstore.dev)
[![SLSA 3](https://slsa.dev/images/gh-badge-level3.svg)](https://slsa.dev)

This image runs a statically linked iperf3 binary on `scratch` as UID/GID `1000:1000`.
It supports TCP, UDP, reverse mode and OpenSSL authentication. SCTP is disabled.

## Image tags

* `latest` tracks the current release of this image.
* `<version>` uses the upstream iperf3 version, for example `3.22.2`.
* `<version>-<commit>` includes the first seven characters of this repository's Git commit.

The `edge` tag is retired. Switch to `latest` to receive updates.

## Supported Architectures

* linux/amd64
* linux/arm64
* linux/arm/v7

## Usage

### Run a server (default)

```bash
docker run -d --name iperf3 --restart unless-stopped -p 5201:5201/tcp -p 5201:5201/udp mikaeloduh/iperf3
```

### Run a client

Pass iperf3 options directly to the image. Replace `server.example.com` with your server's address.

```bash
docker run --rm mikaeloduh/iperf3 -c server.example.com
```

### Docker Compose

```yaml
services:
  iperf3:
    image: mikaeloduh/iperf3:latest
    container_name: iperf3
    restart: unless-stopped
    ports:
      - "5201:5201/udp"
      - "5201:5201/tcp"
```

## Build and test locally

The official GCC 15 image builds iperf3 with static glibc and OpenSSL.
BuildKit verifies the `iperf-<version>.tar.gz` attachment from
[ESnet's GitHub Releases](https://github.com/esnet/iperf/releases) against the SHA-256 pinned in the Dockerfile.
Renovate tracks the GCC 15 image digest separately from the iperf3 version and checksum.

```bash
docker build -t mikaeloduh/iperf3:scratch-test .
./scripts/smoke-test.sh mikaeloduh/iperf3:scratch-test
```

The smoke test checks the version, authentication support and non-root user,
then connects to the default server by Docker DNS over TCP, reverse TCP and UDP.
For a read-only root filesystem, mount a writable `/tmp` with `--tmpfs /tmp` for stream buffers.

## Signatures & Attestations

This image is signed via **Sigstore Keyless (OIDC)**, with **SLSA Provenance** and **SBOM** attached as **OCI 1.1 Referrers**.

Trivy scans the final image. Static libraries can be missing from the scan results and SBOM because the runtime image has no package database.

Issuer:

```
https://token.actions.githubusercontent.com
```

Subject (Regexp):

```
^https://github\.com/mikaeloduh/iperf3/.+
```
