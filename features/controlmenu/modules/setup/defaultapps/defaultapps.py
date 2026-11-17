#!/usr/bin/env python3
"""
defaultapps.py
============================================================

Purpose:
    Reads and sets which app opens links and files, for
    Control Menu › Setup › System › Default apps.

Usage:
    defaultapps.py status                  Every category with its current
                                           app and the apps that can do it (JSON)
    defaultapps.py set <category> <app>    e.g. set browser firefox.desktop

Categories (change them in CATEGORIES below):
    browser, files, images, pdf, video, music, text, mail

Note:
    Uses xdg-mime (xdg-utils), the same setting every program reads.
    Apps are found in the usual .desktop folders (also Flatpak).
    An app counts as a candidate if its MimeType lists one of the
    category's file types, or if its Categories has the matching
    freedesktop category (CATEGORY_HINTS), e.g. Code OSS = TextEditor.
    For the browser, xdg-settings is set too.
============================================================
"""

import configparser
import json
import os
import subprocess
import sys

# id, label, glyph, the file types it covers (the first one is checked).
CATEGORIES = [
    ("browser", "Web browser", "\U000F059F", ["x-scheme-handler/https", "x-scheme-handler/http", "text/html"]),
    ("files", "File manager", "\U000F024B", ["inode/directory"]),
    ("images", "Image viewer", "\U000F02E9", ["image/png", "image/jpeg", "image/webp", "image/gif"]),
    ("pdf", "PDF viewer", "\U000F0226", ["application/pdf"]),
    ("video", "Video player", "\U000F0567", ["video/mp4", "video/x-matroska", "video/webm"]),
    ("music", "Music player", "\U000F075A", ["audio/mpeg", "audio/flac", "audio/ogg"]),
    ("text", "Text editor", "\U000F09ED", ["text/plain"]),
    ("mail", "Email", "\U000F01EE", ["x-scheme-handler/mailto"]),
]

# Freedesktop Categories that also count as "can do this".
CATEGORY_HINTS = {
    "browser": "WebBrowser",
    "files": "FileManager",
    "text": "TextEditor",
    "mail": "Email",
}


def run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=10).stdout.strip()
    except Exception:
        return ""


def app_folders():
    home = os.path.expanduser(os.environ.get("XDG_DATA_HOME", "~/.local/share"))
    dirs = [home] + os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")
    dirs += [os.path.expanduser("~/.local/share/flatpak/exports/share"), "/var/lib/flatpak/exports/share"]
    seen = []
    for d in dirs:
        folder = os.path.join(d, "applications")
        if os.path.isdir(folder) and folder not in seen:
            seen.append(folder)
    return seen


def desktop_files():
    """desktop id -> {name, mimes, cats}; the first folder wins (user over system)."""
    apps = {}
    for folder in app_folders():
        for root, _, files in os.walk(folder):
            for file in files:
                if not file.endswith(".desktop"):
                    continue
                # Subfolders become part of the id: kde/foo.desktop -> kde-foo.desktop
                app_id = os.path.relpath(os.path.join(root, file), folder).replace("/", "-")
                if app_id in apps:
                    continue
                parser = configparser.RawConfigParser(strict=False, interpolation=None)
                try:
                    parser.read(os.path.join(root, file), encoding="utf-8")
                    entry = parser["Desktop Entry"]
                except Exception:
                    continue
                if entry.get("Hidden", "").lower() == "true" or entry.get("NoDisplay", "").lower() == "true":
                    apps[app_id] = None  # hidden: also hides system copies
                    continue
                mimes = [m for m in entry.get("MimeType", "").split(";") if m]
                cats = [c for c in entry.get("Categories", "").split(";") if c]
                apps[app_id] = {"name": entry.get("Name", app_id), "mimes": mimes, "cats": cats}
    return {k: v for k, v in apps.items() if v}


def status():
    apps = desktop_files()
    result = []
    for cat_id, label, glyph, mimes in CATEGORIES:
        current = run(["xdg-mime", "query", "default", mimes[0]])
        hint = CATEGORY_HINTS.get(cat_id)
        candidates = sorted(
            ({"desktop": app_id, "name": app["name"]} for app_id, app in apps.items()
             if any(m in app["mimes"] for m in mimes) or (hint and hint in app["cats"])),
            key=lambda a: a["name"].lower())
        result.append({
            "id": cat_id, "label": label, "icon": glyph, "mimes": mimes,
            "current": current,
            "currentName": apps.get(current, {}).get("name", current) if current else "",
            "candidates": candidates,
        })
    print(json.dumps(result, ensure_ascii=False))


def set_default(cat_id, desktop):
    category = next((c for c in CATEGORIES if c[0] == cat_id), None)
    if not category:
        sys.exit(f"Unknown category: {cat_id}")
    if desktop not in desktop_files():
        sys.exit(f"Unknown app: {desktop}")
    subprocess.run(["xdg-mime", "default", desktop] + category[3], check=True)
    if cat_id == "browser":
        run(["xdg-settings", "set", "default-web-browser", desktop])
    status()


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "status":
        status()
    elif command == "set" and len(sys.argv) == 4:
        set_default(sys.argv[2], sys.argv[3])
    else:
        sys.exit("Usage: defaultapps.py status | set <category> <app.desktop>")
