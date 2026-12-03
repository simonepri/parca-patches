#!/usr/bin/env bash
# Build the patched parca-agent image with upstream's own Dockerfile for linux/amd64 and linux/arm64, push it to GHCR, and join both under one tag.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
IMAGE="${PARCA_AGENT_IMAGE:?PARCA_AGENT_IMAGE is not set; run through mise}"
TAG="${PARCA_AGENT_IMAGE_TAG:?PARCA_AGENT_IMAGE_TAG is not set; run through mise}"

if docker buildx imagetools inspect "$IMAGE:$TAG" >/dev/null 2>&1; then
  echo "$IMAGE:$TAG is already published; skipping."
  exit 0
fi
SRC="$ROOT/third_party/parca-agent"

# Upstream's Dockerfile copies a prebuilt binary from its build context, so,
# like upstream's goreleaser release, each architecture is built and pushed
# on its own and a manifest list then joins them.
for arch in amd64 arm64; do
  "$ROOT/build/parca-agent/binary.sh" "$arch"
  echo "Publishing parca-agent image $IMAGE:$TAG-$arch..."
  docker buildx build \
    -f "$SRC/Dockerfile" \
    --pull \
    --platform "linux/$arch" \
    --label "org.opencontainers.image.source=https://github.com/simonepri/parca-patches" \
    --label "org.opencontainers.image.description=parca-agent with upstream fixes applied as patches." \
    --label "org.opencontainers.image.licenses=Apache-2.0" \
    -t "$IMAGE:$TAG-$arch" \
    --push \
    "$SRC/dist/linux-$arch"
done

echo "Publishing parca-agent image $IMAGE:$TAG..."
docker buildx imagetools create \
  -t "$IMAGE:$TAG" \
  -t "$IMAGE:latest" \
  "$IMAGE:$TAG-amd64" \
  "$IMAGE:$TAG-arm64"
