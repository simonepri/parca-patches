#!/usr/bin/env bash
# Run the parcagpu unit and mock tests that need no GPU or root inside upstream's build toolchain image.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

echo "Running parcagpu unit tests..."
docker buildx build \
  -f "$ROOT/build/parcagpu/test.Dockerfile" \
  --progress plain \
  "$ROOT/third_party/parcagpu"
