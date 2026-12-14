#!/usr/bin/env bash
# Открывает HTML-прототип Forma Shell в Helium отдельным окном,
# а не во встроенной панели браузера OpenCode.
#
#   previews/open.sh                      # shell-direction
#   previews/open.sh shell-direction
#   previews/open.sh path/to/index.html
#   FORMA_PREVIEW_BROWSER=brave previews/open.sh
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
target="${1:-shell-direction}"

if [[ "$target" != /* ]]; then
  if [[ -e "$root/$target" ]]; then
    target="$root/$target"
  fi
fi
if [[ -d "$target" ]]; then
  target="$target/index.html"
fi
if [[ ! -f "$target" ]]; then
  echo "Прототип не найден: ${1:-shell-direction}" >&2
  exit 1
fi

url="$(python3 - "$target" <<'PY'
import pathlib
import sys
print(pathlib.Path(sys.argv[1]).resolve().as_uri())
PY
)"

browser="${FORMA_PREVIEW_BROWSER:-helium-browser}"
if ! command -v "$browser" >/dev/null 2>&1; then
  echo "Браузер не найден: $browser" >&2
  echo "Укажите другой через FORMA_PREVIEW_BROWSER." >&2
  exit 1
fi

# Отдельный сеанс, чтобы окно не зависело от терминала/сессии агента.
nohup setsid "$browser" --new-window "$url" >/dev/null 2>&1 </dev/null &
