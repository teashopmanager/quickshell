#!/usr/bin/env python3
"""
transcode.py
============================================================

Purpose:
    Makes a smaller copy of an image in low, medium or high quality,
    for Control Menu › Trigger › Transcode.

Usage:
    transcode.py list                    Recent images as JSON lines:
                                         {"path", "name", "folder", "size"}
    transcode.py convert <path> <level>  Writes <name>-<level>.jpg next to
                                         the image and prints the result

Levels (change them in LEVELS below):
    low     longest side 1280 px, JPEG quality 70   (chat, email)
    medium  longest side 1920 px, JPEG quality 82   (web, documents)
    high    longest side 3840 px, JPEG quality 92   (keep, print)

Note:
    Images are never made larger. Images with transparency are saved
    as PNG instead of JPEG, so the transparency is kept.
    Needs Pillow:  sudo pacman -S python-pillow
============================================================
"""

import json
import os
import sys
from pathlib import Path

from PIL import Image, ImageOps

LEVELS = {
    "low": (1280, 70),
    "medium": (1920, 82),
    "high": (3840, 92),
}
# Folders searched for images, newest first.
FOLDERS = ["~/Pictures", "~/Downloads", "~/Desktop"]
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".bmp", ".tif", ".tiff", ".gif"}
LIMIT = 400


def human(size):
    for unit in ["B", "KB", "MB", "GB"]:
        if size < 1024 or unit == "GB":
            return f"{size:.0f} {unit}" if unit == "B" else f"{size:.1f} {unit}"
        size /= 1024


def list_images():
    found = []
    for folder in FOLDERS:
        root = Path(os.path.expanduser(folder))
        if not root.is_dir():
            continue
        for path in root.rglob("*"):
            # Skip hidden folders and copies this script made.
            if any(part.startswith(".") for part in path.relative_to(root).parts):
                continue
            if path.suffix.lower() in EXTENSIONS and path.is_file() and not path.stem.endswith(("-low", "-medium", "-high")):
                found.append(path)
    found.sort(key=lambda p: p.stat().st_mtime, reverse=True)
    home = os.path.expanduser("~")
    for path in found[:LIMIT]:
        print(json.dumps({
            "path": str(path),
            "name": path.name,
            "folder": str(path.parent).replace(home, "~", 1),
            "size": human(path.stat().st_size),
        }))


def convert(source, level):
    if level not in LEVELS:
        sys.exit(f"Unknown level: {level} (low, medium or high)")
    longest, quality = LEVELS[level]
    source = Path(source)
    image = Image.open(source)
    image = ImageOps.exif_transpose(image)  # phone photos: keep them upright
    original = image.size
    image.thumbnail((longest, longest), Image.LANCZOS)  # never upscales

    has_alpha = image.mode in ("RGBA", "LA") or (image.mode == "P" and "transparency" in image.info)
    if has_alpha:
        target = source.with_name(f"{source.stem}-{level}.png")
        image.convert("RGBA").save(target, optimize=True)
    else:
        target = source.with_name(f"{source.stem}-{level}.jpg")
        image.convert("RGB").save(target, quality=quality, optimize=True, progressive=True)

    print(json.dumps({
        "path": str(target),
        "name": target.name,
        "from": f"{original[0]}x{original[1]}, {human(source.stat().st_size)}",
        "to": f"{image.size[0]}x{image.size[1]}, {human(target.stat().st_size)}",
    }))


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "list":
        list_images()
    elif command == "convert" and len(sys.argv) == 4:
        convert(sys.argv[2], sys.argv[3])
    else:
        sys.exit("Usage: transcode.py list | convert <path> low|medium|high")
