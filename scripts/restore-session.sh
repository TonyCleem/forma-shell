#!/usr/bin/env bash
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel"
state_dir="${XDG_CONFIG_HOME:-$HOME/.config}/forma"
backup_state="$state_dir/session-backup-path"

backup_dir=${1:-}
if [[ -z "$backup_dir" && -f "$backup_state" ]]; then
    backup_dir=$(cat "$backup_state")
fi
if [[ -z "$backup_dir" || ! -d "$backup_dir" ]]; then
    latest=$(find "$config_dir" -maxdepth 1 -type d -name 'backup-pre-forma-*' 2>/dev/null | sort | tail -n 1)
    backup_dir=${latest:-}
fi
if [[ -z "$backup_dir" || ! -f "$backup_dir/config.toml" || ! -d "$backup_dir/config.d" ]]; then
    printf 'Резервная копия конфигурации Umbriel не найдена.\n' >&2
    printf 'Использование: %s [путь-к-backup-pre-forma-*]\n' "$0" >&2
    exit 1
fi

cp -a "$backup_dir/config.toml" "$config_dir/config.toml"
cp -a "$backup_dir/config.d/." "$config_dir/config.d/"
if [[ -f "$backup_dir/noctalia.toml" ]]; then
    cp -a "$backup_dir/noctalia.toml" "$config_dir/noctalia.toml"
fi

if command -v umbriel >/dev/null 2>&1; then
    umbriel config validate
fi

printf 'Конфигурация Umbriel восстановлена из %s\n' "$backup_dir"
printf 'Для возврата прежней оболочки в автозапуск перезапустите сессию Umbriel.\n'
printf 'Ссылка ~/.local/bin/forma оставлена; удалите её вручную при необходимости.\n'
