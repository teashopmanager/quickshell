#!/usr/bin/env python3
"""
clipboard.py
============

Purpose:
    Provides clipboard history operations for Quickshell.
    Reads, restores and deletes clipboard entries using
    cliphist and wl-copy on Wayland.

Customization:
    - Change CACHE to use another image preview directory.
    - Update mime() to support additional image formats.
    - Update history() to change how entries are listed.

Extending:
    - Add new commands in main().
    - Add additional MIME types in mime().
    - Extend listing() to return more entry information.

Removing:
    - Remove image preview functions if only text is needed.
    - Keep the JSON output format compatible with ClipboardService.qml.

Note:
    - Requires Python 3, cliphist and wl-copy.
    - Clipboard history must be collected by cliphist separately.
    - Outputs JSON for the list command.
    - Does not contain any visual interface or theme styling.
"""

import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys


HOME = Path.home()

CACHE = Path(os.environ.get("XDG_CACHE_HOME", HOME / ".cache")) / "quickshell-clipboard"


# Runs an external command and returns its output.
def run(*args, data=None):
    result = subprocess.run(
        args,
        input=data,
        stdout=subprocess.DEVNULL if args[0] == "wl-copy" else subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=True,
    )

    return result.stdout


# Identifies supported image formats or plain text.
def mime(data):
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png", ".png"

    if data.startswith(b"\xff\xd8\xff"):
        return "image/jpeg", ".jpg"

    if data.startswith((b"GIF87a", b"GIF89a")):
        return "image/gif", ".gif"

    if data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        return "image/webp", ".webp"

    if data.startswith(b"BM"):
        return "image/bmp", ".bmp"

    return "text/plain;charset=utf-8", ""


# Saves image data to the cache for thumbnail previews.
def preview_image(data):
    _, extension = mime(data)

    if not extension:
        return ""

    CACHE.mkdir(parents=True, exist_ok=True)

    digest = hashlib.sha256(data).hexdigest()
    path = CACHE / (digest + extension)

    if not path.exists():
        path.write_bytes(data)

    return path.as_uri()


# Retrieves clipboard history from cliphist.
def history():
    try:
        raw = run("cliphist", "list").decode("utf-8", "replace")
    except (OSError, subprocess.CalledProcessError):
        return []

    items = []

    for index, line in enumerate(raw.splitlines()):
        if "\t" not in line:
            continue

        ident, preview = line.split("\t", 1)

        if not ident.isdigit():
            continue

        items.append(
            {
                "key": "h:" + ident,
                "preview": preview,
                "image": "",
                "order": index,
            }
        )

    return items


# Decodes a clipboard entry using its cliphist identifier.
def decoded(ident):
    return run("cliphist", "decode", ident)


# Returns clipboard history as JSON.
def listing():
    items = history()

    for item in items:
        if item["preview"].startswith(("[[ binary data", "[binary data")):
            try:
                item["image"] = preview_image(decoded(item["key"][2:]))
            except (OSError, subprocess.CalledProcessError):
                pass

    print(json.dumps(items, ensure_ascii=False))


# Restores or deletes a clipboard history entry.
def action(command, key):
    if not key.startswith("h:") or not key[2:].isdigit():
        raise ValueError("Invalid clipboard entry key")

    ident = key[2:]

    if command == "select":
        data = decoded(ident)
        content_type, _ = mime(data)

        run(
            "wl-copy",
            "--type",
            content_type,
            data=data,
        )

    elif command == "delete":
        run(
            "cliphist",
            "delete",
            data=(ident + "\n").encode(),
        )
    # Clears the entire clipboard history and current clipboard.


def clear_all():
    run("cliphist", "wipe")
    run("wl-copy", "--clear")
    run("wl-copy", "--primary", "--clear")


# Handles commands from ClipboardService.qml.
def main():
    if len(sys.argv) == 2 and sys.argv[1] == "list":
        listing()

    elif len(sys.argv) == 2 and sys.argv[1] == "clear":
        clear_all()

    elif len(sys.argv) == 3 and sys.argv[1] in ("select", "delete"):
        action(sys.argv[1], sys.argv[2])

    else:
        raise ValueError("Usage: clipboard.py list | clear | (select|delete) KEY")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(
            f"Clipboard error: {error}",
            file=sys.stderr,
        )
        sys.exit(1)
