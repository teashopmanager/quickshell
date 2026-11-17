#!/usr/bin/env bash
#
# split-appearance.sh
# ============================================================
#
# Moves every section that has its own file (sectionFiles in
# appearance/Appearance.qml) out of state/appearance.json into
# state/<file>.json. What stays in appearance.json is the look and feel:
# theme, typography, icons, layout, effects, popups.
#
# Usage:
#     split-appearance.sh          split once (run with Quickshell stopped)
#
# Note:
#     A backup of the old file is saved as ~/appearance.json.before-split
#     (outside ~/.config/quickshell, which Quickshell scans).
#     A section file that already exists is never overwritten; that section
#     is then left in appearance.json and reported.
#     The list below must match sectionFiles in Appearance.qml.
#
# ============================================================

set -euo pipefail

STATE="${QS_CONFIG:-$HOME/.config/quickshell}/state"
BACKUP="$HOME/appearance.json.before-split"

if [[ ! -f "$STATE/appearance.json" ]]; then
    echo "No $STATE/appearance.json" >&2
    exit 1
fi

cp -f "$STATE/appearance.json" "$BACKUP"
echo "→ Backup: $BACKUP"

python3 - "$STATE" <<'PY'
import json, os, sys

state = sys.argv[1]
section_files = {
    "bar": "bar.json",
    "barPresets": "bar-presets.json",
    "notifications": "notifications.json",
    "screensaver": "screensaver.json",
    "greeter": "greeter.json",
    "terminal": "terminal.json",
    "weather": "weather.json",
    "switcher": "switcher.json",
}

path = os.path.join(state, "appearance.json")
with open(path, encoding="utf-8") as f:
    data = json.load(f)

for section, name in section_files.items():
    if section not in data:
        continue
    target = os.path.join(state, name)
    if os.path.exists(target):
        print(f"! {name} already exists: '{section}' stays in appearance.json")
        continue
    with open(target, "w", encoding="utf-8") as f:
        json.dump(data.pop(section), f, indent=2, ensure_ascii=False)
        f.write("\n")
    print(f"→ {section} → state/{name}")

with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
print("→ state/appearance.json now holds:", ", ".join(data.keys()) or "nothing")
PY
