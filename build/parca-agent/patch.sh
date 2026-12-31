#!/usr/bin/env bash
# Clone the pinned upstream parca-agent main commit into third_party/parca-agent, apply patches/parca-agent, and patch its Go dependencies with patches/parca-agent/<dependency>.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
UPSTREAM="${PARCA_AGENT_UPSTREAM:?PARCA_AGENT_UPSTREAM is not set; run through mise}"
TARGET="$ROOT/third_party/parca-agent"
PATCH_DIR="$ROOT/patches/parca-agent"
# Go modules parca-agent builds that can carry patches: patches/parca-agent/<dir> patches <module>.
DEPENDENCIES=(
  "ebpf-profiler=go.opentelemetry.io/ebpf-profiler"
  "procctl=github.com/parca-dev/procctl"
)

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
dependency_patches=()
for dep in "${DEPENDENCIES[@]}"; do
  dependency_patches+=("$PATCH_DIR/${dep%%=*}"/*.patch)
done
shopt -u nullglob

all_patches=(${patches[@]+"${patches[@]}"} ${dependency_patches[@]+"${dependency_patches[@]}"})
want=$( (printf "%s\n" "$UPSTREAM"; if [ ${#all_patches[@]} -gt 0 ]; then cat "${all_patches[@]}"; fi) | git hash-object --stdin)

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

# For each dependency with patches, copy the module version parca-agent's go.mod pins (after any
# replace directive) from the Go module cache, which verifies it against go.sum, into <dir>/, patch
# the copy, and point a replace directive at it.
shopt -s nullglob
for dep in "${DEPENDENCIES[@]}"; do
  dir="${dep%%=*}" module="${dep#*=}"
  dep_patches=("$PATCH_DIR/$dir"/*.patch)
  [ ${#dep_patches[@]} -gt 0 ] || continue
  pinned=$(go list -m -f '{{if .Replace}}{{.Replace.Path}}@{{.Replace.Version}}{{else}}{{.Path}}@{{.Version}}{{end}}' "$module")
  echo "Copying $pinned into $dir..."
  cp -R "$(go mod download -json "$pinned" | jq -er .Dir)" "$dir"
  chmod -R u+w "$dir"
  for p in "${dep_patches[@]}"; do
    echo "Applying $dir patch $(basename "$p")..."
    git apply --directory="$dir" --whitespace=nowarn "$p"
  done
  go mod edit -replace "$module=./$dir"
done
shopt -u nullglob

echo "$want" > "$stamp"
echo "parca-agent patches successfully applied."
