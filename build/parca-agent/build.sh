#!/usr/bin/env bash
# Build the patched parca-agent image with upstream's own Dockerfile for the local platform and load it into the local Docker daemon.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TAG="${PARCA_AGENT_IMAGE_TAG:?PARCA_AGENT_IMAGE_TAG is not set; run through mise}"
ARCH="$(go env GOARCH)"
SRC="$ROOT/third_party/parca-agent"

"$ROOT/build/parca-agent/binary.sh" "$ARCH"

echo "Building parca-agent image: local/parca-agent:$TAG..."
docker buildx build \
  -f "$SRC/Dockerfile" \
  --pull \
  --platform "linux/$ARCH" \
  --label "org.opencontainers.image.source=https://github.com/simonepri/parca-patches" \
  --label "org.opencontainers.image.description=parca-agent with upstream fixes applied as patches." \
  --label "org.opencontainers.image.licenses=Apache-2.0" \
  -t "local/parca-agent:$TAG" \
  --load \
  "$SRC/dist/linux-$ARCH"
echo "Built parca-agent image: local/parca-agent:$TAG"
