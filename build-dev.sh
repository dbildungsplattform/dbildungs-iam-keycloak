#!/bin/bash
#
# Builds the local development image.
# Usage: ./build-dev.sh [path/to/keycloak-providers.jar]
# Without an argument, the provider release pinned in the Dockerfile is used.
# With an argument, that locally built provider JAR is used instead (e.g. from dbildungs-iam-keycloak-providers/target).

set -euo pipefail

BUILD_ARGS=()
if [[ $# -ge 1 ]]; then
    PROVIDERS_DIR=$(mktemp -d)
    trap 'rm -rf "$PROVIDERS_DIR"' EXIT
    cp "$1" "$PROVIDERS_DIR/keycloak-providers.jar"
    BUILD_ARGS+=(--build-context "spsh-providers=$PROVIDERS_DIR")
fi

docker build ${BUILD_ARGS[@]+"${BUILD_ARGS[@]}"} --target development -t ghcr.io/dbildungsplattform/dbildungs-iam-keycloak .
