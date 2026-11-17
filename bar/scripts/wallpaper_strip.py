#!/usr/bin/env python3
"""
wallpaper_strip.py
============================================================

Purpose:
    Finds the colors of the wallpaper behind the bar, so the bar can
    pick a readable text color for groups without a background.

Usage:
    wallpaper_strip.py <position> <thickness> <buckets>
        position   top | bottom | left | right   (BarStyle.position)
        thickness  the bar's thickness in px      (BarStyle.thickness)
        buckets    how many pieces along the bar  (e.g. 48)

Output:
    One JSON object: monitor name -> list of "#rrggbb", one per piece,
    from left to right (or top to bottom for a left/right bar).
    {"DP-1": ["#2e3440", "#3b4252", ...]}

Note:
    The wallpaper comes from "swww query" (or "awww query"), the monitor
    sizes from "hyprctl monitors -j". The image is scaled to cover the
    screen and cropped in the middle, like swww's default "crop" mode.
    Needs Pillow:  sudo pacman -S python-pillow
============================================================
"""

import json
import re
import subprocess
import sys

from PIL import Image


def run(cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=10).stdout
    except Exception:
        return ""


def wallpapers():
    """Monitor name -> image path, from swww (or awww, its new name)."""
    output = run(["swww", "query"]) or run(["awww", "query"])
    found = {}
    for line in output.splitlines():
        # "DP-1: 2560x1440, scale: 1, currently displaying: image: /path"
        # (newer versions start the line with ": ")
        match = re.match(r"^[:\s]*([^:\s]+):.*image:\s*(.+)$", line)
        if match:
            found[match.group(1)] = match.group(2).strip()
    return found


def strip_colors(image, width, height, position, thickness, buckets):
    """Average colors of the bar's strip on a width x height screen."""
    iw, ih = image.size
    # Cover: scale so the image fills the screen, crop the overflow evenly.
    scale = max(width / iw, height / ih)
    left = (iw - width / scale) / 2
    top = (ih - height / scale) / 2

    if position == "bottom":
        box = (0, height - thickness, width, height)
    elif position == "left":
        box = (0, 0, thickness, height)
    elif position == "right":
        box = (width - thickness, 0, width, height)
    else:
        box = (0, 0, width, thickness)

    # Screen box -> image box.
    crop = (
        left + box[0] / scale,
        top + box[1] / scale,
        left + box[2] / scale,
        top + box[3] / scale,
    )
    strip = image.crop(tuple(round(v) for v in crop))
    vertical = position in ("left", "right")
    # BOX resampling averages every pixel that falls into a piece.
    small = strip.resize((1, buckets) if vertical else (buckets, 1), Image.BOX)
    pixels = [small.getpixel((0, i) if vertical else (i, 0)) for i in range(buckets)]
    return ["#%02x%02x%02x" % p[:3] for p in pixels]


def main():
    position = sys.argv[1] if len(sys.argv) > 1 else "top"
    thickness = int(sys.argv[2]) if len(sys.argv) > 2 else 28
    buckets = int(sys.argv[3]) if len(sys.argv) > 3 else 48

    try:
        monitors = json.loads(run(["hyprctl", "monitors", "-j"]) or "[]")
    except Exception:
        monitors = []
    paths = wallpapers()

    result = {}
    for monitor in monitors:
        name = monitor.get("name", "")
        path = paths.get(name)
        if not path:
            continue
        try:
            image = Image.open(path).convert("RGB")
        except Exception:
            continue
        scale = monitor.get("scale", 1) or 1
        # Rotated screens (transform 1, 3, 5, 7) swap width and height.
        width, height = monitor["width"], monitor["height"]
        if monitor.get("transform", 0) % 2 == 1:
            width, height = height, width
        result[name] = strip_colors(image, width, height, position, round(thickness * scale), buckets)

    print(json.dumps(result))


if __name__ == "__main__":
    main()
