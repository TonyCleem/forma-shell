#!/usr/bin/env bash
# Runs the Ambient window strip geometry/reorder lab in a separate Quickshell
# instance and fails on any geometry assertion.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
tmp="${TMPDIR:-/tmp}/forma-ambient-drag-test"
out="/tmp/opencode/ambient-drag-native.png"
log="$root/tests/ambient-drag/qs.log"
mkdir -p "$(dirname "$out")"
rm -rf "$tmp"
mkdir -p "$tmp"
for dir in theme config components services compositors modules utils; do
  ln -s "$root/$dir" "$tmp/$dir"
done
cp "$root/tests/ambient-drag/shell.qml" "$tmp/shell.qml"
rm -f "$out" "$log"
qs -p "$tmp" --no-duplicate > "$log" 2>&1 &
pid=$!
for _ in $(seq 1 80); do
  [[ -f "$out" ]] && break
  sleep 0.1
done
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true
if [[ ! -f "$out" ]]; then
  echo "ambient-drag: no screenshot produced" >&2
  exit 1
fi
cp "$out" "$root/tests/ambient-drag/ambient-drag-native.png"
if grep -aq "FAIL" "$log"; then
  grep -a "FAIL\|RESULT" "$log" >&2
  exit 1
fi
grep -a "RESULT" "$log"
