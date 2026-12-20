#!/usr/bin/env python3
"""Move a file into the Freedesktop user trash.

Used as a fallback when `gio trash` refuses a path (for example a screenshot
stored on a system-internal temporary mount).
"""
import datetime
import os
import shutil
import sys
import urllib.parse


def unique_name(files_dir: str, info_dir: str, base: str) -> str:
    name = base or "file"
    stem, extension = os.path.splitext(name)
    index = 1
    while (os.path.lexists(os.path.join(files_dir, name))
           or os.path.exists(os.path.join(info_dir, name + ".trashinfo"))):
        name = f"{stem}.{index}{extension}"
        index += 1
    return name


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: trash-file.py <path>", file=sys.stderr)
        return 2
    source = os.path.abspath(sys.argv[1])
    if not os.path.lexists(source):
        print(f"not found: {source}", file=sys.stderr)
        return 1

    data_home = os.environ.get("XDG_DATA_HOME") or os.path.join(
        os.environ.get("HOME", ""), ".local", "share")
    trash_dir = os.path.join(data_home, "Trash")
    files_dir = os.path.join(trash_dir, "files")
    info_dir = os.path.join(trash_dir, "info")
    os.makedirs(files_dir, exist_ok=True)
    os.makedirs(info_dir, exist_ok=True)

    name = unique_name(files_dir, info_dir, os.path.basename(source))
    destination = os.path.join(files_dir, name)
    info_path = os.path.join(info_dir, name + ".trashinfo")
    try:
        shutil.move(source, destination)
    except OSError as error:
        print(str(error), file=sys.stderr)
        return 1

    deletion_date = datetime.datetime.now().strftime("%Y-%m-%dT%H:%M:%S")
    path_value = urllib.parse.quote(source, safe="/")
    try:
        with open(info_path, "w", encoding="utf-8") as info_file:
            info_file.write(
                "[Trash Info]\n"
                f"Path={path_value}\n"
                f"DeletionDate={deletion_date}\n")
    except OSError as error:
        print(str(error), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
