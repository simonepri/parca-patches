#!/usr/bin/env bash
# Clone the pinned upstream parca-agent main commit into third_party/parca-agent and apply patches/parca-agent on top of it.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
UPSTREAM="${PARCA_AGENT_UPSTREAM:?PARCA_AGENT_UPSTREAM is not set; run through mise}"
TARGET="$ROOT/third_party/parca-agent"
PATCH_DIR="$ROOT/patches/parca-agent"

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
shopt -u nullglob

want=$( (printf "%s\n" "$UPSTREAM"; if [ ${#patches[@]} -gt 0 ]; then cat "${patches[@]}"; fi) | git hash-object --stdin)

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

echo "$want" > "$stamp"
echo "parca-agent patches successfully applied."
