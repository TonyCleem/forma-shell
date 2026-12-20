#!/bin/sh
# Region screenshot: select an area with slurp, save it to the Pictures folder,
# copy it to the clipboard and notify Forma Shell about the saved file.
set -eu

pictures="$(xdg-user-dir PICTURES 2>/dev/null || true)"
[ -n "$pictures" ] || pictures="$HOME/Pictures"
dir="$pictures/Screenshots"
mkdir -p "$dir"

if ! geom=$(slurp); then
    # Selection cancelled (for example with Escape).
    exit 0
fi

file="$dir/Screenshot_$(date '+%Y-%m-%d_%H-%M-%S').png"
grim -g "$geom" "$file"
wl-copy < "$file"

if command -v forma >/dev/null 2>&1; then
    forma screenshot-notify "$file" >/dev/null 2>&1 || true
fi
