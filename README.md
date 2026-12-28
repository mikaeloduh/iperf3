# iperf3

[![GitHub Workflow Status](https://img.shields.io/github/actions/workflow/status/mikaeloduh/iperf3/cicd.yml?branch=dev&label=Build&logo=github)](https://github.com/mikaeloduh/iperf3/actions)
[![Trivy Scan](https://img.shields.io/github/actions/workflow/status/mikaeloduh/iperf3/cicd.yml?branch=dev&label=Trivy%20Scan&logo=trivy)](https://github.com/mikaeloduh/iperf3/actions/workflows/cicd.yml)
[![Docker Image Version](https://img.shields.io/docker/v/mikaeloduh/iperf3?sort=date&logo=docker)](https://hub.docker.com/r/mikaeloduh/iperf3/tags)
[![Signed with Sigstore](https://img.shields.io/badge/sigstore-signed-purple?logo=sigstore)](https://sigstore.dev)
[![SLSA 3](https://slsa.dev/images/gh-badge-level3.svg)](https://slsa.dev)

Minimal iperf3 image built from `scratch` with OpenSSL and SCTP support.

## Image tags

* `dev` tracks the experimental scratch build.
* `latest` and `edge` still use Alpine during testing.

## Supported Architectures

* linux/amd64
* linux/arm64
* linux/arm/v7

## Usage

### Run a server (default)

```bash
docker run -d --name iperf3 --restart unless-stopped --network host --read-only --tmpfs /tmp mikaeloduh/iperf3:dev
```

### Docker Compose

```yaml
services:
  iperf3:
    image: mikaeloduh/iperf3:dev
    container_name: iperf3
    restart: unless-stopped
    network_mode: host
    read_only: true
    tmpfs:
      - /tmp
```

## Build and test locally

```bash
docker build -t mikaeloduh/iperf3:scratch-test .
./scripts/test_commands.sh mikaeloduh/iperf3:scratch-test
./scripts/auth_test.sh mikaeloduh/iperf3:scratch-test
```

## Signatures & Attestations

This image is signed via **Sigstore Keyless (OIDC)**, with **SLSA Provenance** and **SBOM** attached as **OCI 1.1 Referrers**.

Issuer:

```
https://token.actions.githubusercontent.com
```

Subject (Regexp):

```
^https://github\.com/mikaeloduh/iperf3/.+
```
