#!/usr/bin/env bash
# Runs the WorkspaceCapsule lab in a separate Quickshell instance.
# The lab needs the project's qs:// import root, so it is assembled from
# symlinks in a temporary directory. It never touches the running shell.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="${TMPDIR:-/tmp}/forma-capsule-test"
out="/tmp/opencode/capsule-native.png"
mkdir -p "$(dirname "$out")"
rm -rf "$tmp"
mkdir -p "$tmp"
for dir in theme config components services compositors modules utils; do
  ln -s "$root/$dir" "$tmp/$dir"
done
cp "$root/tests/workspace-capsule/shell.qml" "$tmp/shell.qml"
rm -f "$out"
qs -p "$tmp" --no-duplicate > "$root/tests/workspace-capsule/qs.log" 2>&1 &
pid=$!
for _ in $(seq 1 80); do
  [[ -f "$out" ]] && break
  sleep 0.1
done
if [[ -f "$out" ]]; then
  cp "$out" "$root/tests/workspace-capsule/capsule-native.png"
fi
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true
