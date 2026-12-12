#!/usr/bin/env bash
# Clone the pinned upstream parca-agent main commit into third_party/parca-agent, apply patches/parca-agent, and patch its ebpf-profiler dependency with patches/parca-agent/ebpf-profiler.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
UPSTREAM="${PARCA_AGENT_UPSTREAM:?PARCA_AGENT_UPSTREAM is not set; run through mise}"
TARGET="$ROOT/third_party/parca-agent"
PATCH_DIR="$ROOT/patches/parca-agent"
PROFILER_MODULE="go.opentelemetry.io/ebpf-profiler"

if [ ! -d "$TARGET/.git" ]; then
  mkdir -p "$ROOT/third_party"
  echo "Cloning parca-agent $UPSTREAM..."
  git init -q "$TARGET"
  git -C "$TARGET" fetch -q --depth 1 https://github.com/parca-dev/parca-agent.git "$UPSTREAM"
  git -C "$TARGET" -c advice.detachedHead=false checkout -q FETCH_HEAD
fi

cd "$TARGET"
stamp=".git/applied-patches"
shopt -s nullglob
patches=("$PATCH_DIR"/*.patch)
profiler_patches=("$PATCH_DIR"/ebpf-profiler/*.patch)
shopt -u nullglob

want=$( (printf "%s\n" "$UPSTREAM"; if [ $((${#patches[@]} + ${#profiler_patches[@]})) -gt 0 ]; then cat ${patches[@]+"${patches[@]}"} ${profiler_patches[@]+"${profiler_patches[@]}"}; fi) | git hash-object --stdin)

if [ -f "$stamp" ] && [ "$(cat "$stamp")" = "$want" ]; then
  echo "Patches already applied to third_party/parca-agent"
  exit 0
fi

if [ -f "$stamp" ] || [ -n "$(git status --porcelain)" ]; then
  echo "third_party/parca-agent has other patches or local changes; delete it to re-apply" >&2
  exit 1
fi

for p in ${patches[@]+"${patches[@]}"}; do
  echo "Applying patch $(basename "$p")..."
  git apply --whitespace=nowarn "$p"
done

# parca-agent builds the ebpf-profiler module that its go.mod replace directive pins. Copy that
# module from the Go module cache, which verifies it against go.sum, into ebpf-profiler/, patch the
# copy, and point the replace directive at it.
if [ ${#profiler_patches[@]} -gt 0 ]; then
  pinned=$(go mod edit -json | jq -er --arg m "$PROFILER_MODULE" \
    '.Replace[] | select(.Old.Path == $m) | "\(.New.Path)@\(.New.Version)"')
  echo "Copying $pinned into ebpf-profiler..."
  cp -R "$(go mod download -json "$pinned" | jq -er .Dir)" ebpf-profiler
  chmod -R u+w ebpf-profiler
  for p in "${profiler_patches[@]}"; do
    echo "Applying ebpf-profiler patch $(basename "$p")..."
    git apply --directory=ebpf-profiler --whitespace=nowarn "$p"
  done
  go mod edit -replace "$PROFILER_MODULE=./ebpf-profiler"
fi

echo "$want" > "$stamp"
echo "parca-agent patches successfully applied."
