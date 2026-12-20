#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel"
config_file="$config_dir/config.toml"
autostart_file="$config_dir/config.d/autostart.toml"
keybinds_file="$config_dir/config.d/keybinds.toml"
state_dir="${XDG_CONFIG_HOME:-$HOME/.config}/forma"
backup_state="$state_dir/session-backup-path"
timestamp=$(date +%Y%m%d-%H%M%S)
backup_dir="$config_dir/backup-pre-forma-$timestamp"

if [[ ! -f "$config_file" ]]; then
    printf 'Конфигурация Umbriel не найдена: %s\n' "$config_file" >&2
    exit 1
fi
if [[ ! -f "$keybinds_file" ]]; then
    printf 'Файл клавиш Umbriel не найден: %s\n' "$keybinds_file" >&2
    exit 1
fi
if ! command -v umbriel >/dev/null 2>&1; then
    printf 'umbriel отсутствует в PATH.\n' >&2
    exit 1
fi

mkdir -p "$state_dir" "$HOME/.local/bin"
existing_backup=""
if [[ -f "$backup_state" ]]; then
    existing_backup=$(cat "$backup_state")
fi
if [[ -n "$existing_backup" && -f "$existing_backup/config.toml" && -d "$existing_backup/config.d" ]]; then
    backup_dir="$existing_backup"
else
    mkdir -p "$backup_dir/config.d"
    cp -a "$config_file" "$backup_dir/config.toml"
    cp -a "$config_dir"/config.d/. "$backup_dir/config.d/"
    if [[ -f "$config_dir/noctalia.toml" ]]; then
        cp -a "$config_dir/noctalia.toml" "$backup_dir/noctalia.toml"
    fi
    printf '%s\n' "$backup_dir" > "$backup_state"
fi

# Install the user-facing command used by the compositor keybinds and autostart.
ln -sfn "$root/scripts/forma" "$HOME/.local/bin/forma"
ln -sfn "$root/scripts/screenshot-region.sh" "$HOME/.local/bin/screenshot-region.sh"
ln -sfn "$root/scripts/trash-file.py" "$HOME/.local/bin/forma-trash"

cat > "$autostart_file" <<'EOF'
# Автозапуск Forma Shell вместе с Umbriel.
# Предыдущая конфигурация сохранена в backup-pre-forma-*.
[general]
autostart = ["forma"]
EOF

python3 - "$keybinds_file" <<'PY'
import pathlib
import re
import sys

path = pathlib.Path(sys.argv[1])
text = path.read_text(encoding="utf-8")

replacements = {
    "Mod": '{ action = "spawn forma launcher", repeat = false }',
    "Alt+Space": '{ action = "spawn forma launcher", repeat = false }',
    "XF86AudioRaiseVolume": '{ action = "spawn forma volume-up", allow_when_locked = true }',
    "XF86AudioLowerVolume": '{ action = "spawn forma volume-down", allow_when_locked = true }',
    "XF86AudioMute": '{ action = "spawn forma volume-mute", allow_when_locked = true, repeat = false }',
    "XF86MonBrightnessUp": '{ action = "spawn forma brightness-up", allow_when_locked = true }',
    "XF86MonBrightnessDown": '{ action = "spawn forma brightness-down", allow_when_locked = true }',
    "Mod+Shift+S": '{ action = "spawn forma screenshot-region", repeat = false }',
}

for key, value in replacements.items():
    pattern = re.compile(r'^(\s*)"' + re.escape(key) + r'"\s*=.*$', re.M)
    line = f'"{key}" = {value}'
    if pattern.search(text):
        text = pattern.sub(lambda match: match.group(1) + line, text, count=1)
    else:
        text = text.rstrip() + f'\n{line}\n'

# These features are outside the first Forma stage. Do not leave keybinds that
# try to talk to a Noctalia shell which is no longer autostarted.
disabled = [
    "Mod+V",
    "Alt+Mod+L",
    "XF86AudioPlay",
    "XF86AudioNext",
    "XF86AudioPrev",
]
for key in disabled:
    pattern = re.compile(r'^(\s*)("' + re.escape(key) + r'"\s*=.*)$', re.M)
    text = pattern.sub(
        lambda match: match.group(1) + "# Forma stage 1 (не реализовано): " + match.group(2),
        text,
        count=1,
    )

path.write_text(text, encoding="utf-8")
PY

if ! umbriel config validate >/tmp/forma-config-validate.txt 2>&1; then
    cat /tmp/forma-config-validate.txt >&2
    printf 'Проверка конфигурации Umbriel не прошла, восстанавливаю резервную копию.\n' >&2
    cp -a "$backup_dir/config.toml" "$config_file"
    cp -a "$backup_dir/config.d/." "$config_dir/config.d/"
    exit 1
fi

printf 'Forma установлена в автозапуск Umbriel.\n'
printf 'Резервная копия: %s\n' "$backup_dir"
printf 'Перезапуск сессии Umbriel необходим, чтобы применился автозапуск.\n'
