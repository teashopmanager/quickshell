#!/usr/bin/env bash
#
# add-theme-icons.sh
# ============================================================
#
# Gives every theme in themes/<id>/theme.json an "icon" (by folder id), starting
# from the symbols the terminal prompt used to keep in its own list. A theme
# that already has an "icon" is left alone, so it is safe to run again.
#
# Usage:
#     add-theme-icons.sh
#
# Note:
#     After this, change a theme's symbol only in its theme.json ("icon", and
#     optionally "iconColor"); the menu and the terminal both follow.
#
# ============================================================

set -euo pipefail

THEMES="${QS_CONFIG:-$HOME/.config/quickshell}/themes"

python3 - "$THEMES" <<'PY'
import json, os, sys

themes = sys.argv[1]
# Folder id -> symbol. The first ones are the symbols the old prompt list had;
# the rest are Font Awesome glyphs from Nerd Fonts (F000-F2E0).
icons = {
    "forest": "󰐅", "ocean": "󰞍", "lavender": "󰉊", "midnight": "󰖔",
    "tokyo-night": "󰨶", "catppuccin": "󰄛", "gruvbox": "󰻝", "nord": "󰜗",
    "rose-pine": "󰧱", "kanagawa": "󱪁", "sunset": "󰖚", "aurora": "󱕅",
    "sakura": "✿",
    "amethyst": "\uf219",
    "ayu-mirage": "\uf186",
    "dracula": "\uf043",
    "ember": "\uf06d",
    "ethereal": "\uf0d0",
    "everforest": "\uf1bb",
    "glacier": "\uf2dc",
    "graphite": "\uf040",
    "jade": "\uf06c",
    "lagoon": "\uf0e9",
    "miasma": "\uf0c2",
    "monokai-pro": "\uf121",
    "nightfox": "\uf1b0",
    "one-dark": "\uf10c",
    "phosphor": "\uf0eb",
    "ristretto": "\uf0f4",
    "solarized-dark": "\uf185",
    "synthwave": "\uf001",
    "vantablack": "\uf111",
}

for folder in sorted(os.listdir(themes)):
    path = os.path.join(themes, folder, "theme.json")
    if not os.path.isfile(path):
        continue
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    name = data.get("name", folder)
    if "icon" in data:
        print(f"  {name}: has an icon already ({data['icon']})")
        continue
    icon = icons.get(folder)
    if not icon:
        print(f"! {name}: no known icon, add \"icon\" to themes/{folder}/theme.json yourself")
        continue
    # Keep "name" first, put "icon" right after it.
    ordered = {}
    for key, value in data.items():
        ordered[key] = value
        if key == "name":
            ordered["icon"] = icon
    if "icon" not in ordered:
        ordered = {"icon": icon, **ordered}
    with open(path, "w", encoding="utf-8") as f:
        json.dump(ordered, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print(f"→ {name}: {icon}")
PY
