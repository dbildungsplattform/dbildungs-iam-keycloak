#!/usr/bin/env bash
#
# Pins the SPSH provider release that the Dockerfile downloads.
#
# Usage:
#   ./scripts/update-providers-version.sh <version> [sha256]
#
# <version> is the provider release version, with or without a leading "v" (e.g. 1.9.0).
# If [sha256] is omitted, it is read from the release's keycloak-providers-<version>.jar.sha256 asset.

set -euo pipefail

RELEASES_URL="https://github.com/dbildungsplattform/dbildungs-iam-keycloak-providers/releases/download"
DOCKERFILE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)/Dockerfile"

die() { printf 'Error: %s\n' "$1" >&2; exit 1; }

[[ $# -ge 1 && $# -le 2 ]] || die "Usage: $(basename "$0") <version> [sha256]"
VERSION="${1#v}"
SHA256="${2:-}"

[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Version '$VERSION' is not a SemVer version (X.Y.Z)."

if [[ -z "$SHA256" ]]; then
    SHA256=$(curl -fsSL --proto '=https' --proto-redir '=https' "$RELEASES_URL/v$VERSION/keycloak-providers-$VERSION.jar.sha256" | cut -d' ' -f1) \
        || die "Could not download the checksum of provider release v$VERSION."
fi
[[ "$SHA256" =~ ^[0-9a-f]{64}$ ]] || die "Checksum '$SHA256' is not a SHA256 hex digest."

grep -q '^ARG PROVIDERS_VERSION=' "$DOCKERFILE" || die "ARG PROVIDERS_VERSION not found in $DOCKERFILE."
grep -q '^ARG PROVIDERS_SHA256=' "$DOCKERFILE" || die "ARG PROVIDERS_SHA256 not found in $DOCKERFILE."

sed -i.bak \
    -e "s/^ARG PROVIDERS_VERSION=.*/ARG PROVIDERS_VERSION=$VERSION/" \
    -e "s/^ARG PROVIDERS_SHA256=.*/ARG PROVIDERS_SHA256=$SHA256/" \
    "$DOCKERFILE"
rm -f "$DOCKERFILE.bak"

printf 'Dockerfile now uses keycloak-providers %s (sha256:%s).\n' "$VERSION" "$SHA256"
