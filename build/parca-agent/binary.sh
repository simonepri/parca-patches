#!/usr/bin/env bash
# Build the patched parca-agent binary for one architecture (amd64 or arm64) into third_party/parca-agent/dist/linux-<arch>, where goreleaser puts it.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TAG="${PARCA_AGENT_IMAGE_TAG:?PARCA_AGENT_IMAGE_TAG is not set; run through mise}"
ARCH="${1:?usage: binary.sh <amd64|arm64>}"
SRC="$ROOT/third_party/parca-agent"

echo "Building parca-agent binary for linux/$ARCH..."
docker buildx build \
  -f "$ROOT/build/parca-agent/binary.Dockerfile" \
  --platform "linux/$ARCH" \
  --target binary \
  --build-arg "VERSION=${TAG#v}" \
  --build-arg "COMMIT=$(git -C "$SRC" rev-parse HEAD)" \
  --build-arg "COMMIT_DATE=$(TZ=UTC git -C "$SRC" log -1 --format=%cd --date=format-local:%Y-%m-%dT%H:%M:%SZ)" \
  --output "type=local,dest=$SRC/dist/linux-$ARCH" \
  "$SRC"
