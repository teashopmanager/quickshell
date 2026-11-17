#!/usr/bin/env python3
"""
keyboard.py
============================================================

Purpose:
    Reads and changes the keyboard layouts in rotation, for
    Control Menu › Setup › Input › Keyboard.

Usage:
    keyboard.py status              The layouts in rotation, as JSON:
                                    [{"layout","variant","code","name"}, ...]
    keyboard.py list                Every layout and variant, one JSON per line
    keyboard.py set se us de:neo    Sets the rotation (first = default),
                                    saves it and applies it at once

Note:
    The rotation is saved in ~/.config/hypr/config/keyboard.lua, which
    hyprland.lua loads after input.lua:  require("config.keyboard")
    Before that file exists, the layouts are read from input.lua.
    It is applied live through "hyprctl dispatch" + hl.config, so no
    reload is needed. Names come from /usr/share/X11/xkb/rules/evdev.lst.
    Switch between the layouts with your usual shortcut (Super+Shift+Space).
============================================================
"""

import json
import os
import re
import subprocess
import sys

HYPR = os.path.expanduser("~/.config/hypr/config")
KEYBOARD_LUA = os.path.join(HYPR, "keyboard.lua")
INPUT_LUA = os.path.join(HYPR, "input.lua")
EVDEV = "/usr/share/X11/xkb/rules/evdev.lst"


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""


def catalog():
    """(layout, variant) -> readable name, from evdev.lst."""
    names = {}
    section = ""
    for line in read(EVDEV).splitlines():
        if line.startswith("!"):
            section = line[1:].strip()
            continue
        match = re.match(r"^\s+(\S+)\s+(.+)$", line)
        if not match:
            continue
        if section == "layout":
            names[(match.group(1), "")] = match.group(2).strip()
        elif section == "variant":
            # "  nodeadkeys      se: Swedish (no dead keys)"
            layout, _, name = match.group(2).partition(":")
            names[(layout.strip(), match.group(1))] = name.strip()
    return names


def entry(layout, variant, names):
    code = layout + (f":{variant}" if variant else "")
    return {"layout": layout, "variant": variant, "code": code,
            "name": names.get((layout, variant), code)}


def current():
    """The rotation: from keyboard.lua, else input.lua, else Swedish."""
    text = read(KEYBOARD_LUA) or read(INPUT_LUA)
    layouts = re.search(r'kb_layout\s*=\s*"([^"]*)"', text)
    variants = re.search(r'kb_variant\s*=\s*"([^"]*)"', text)
    layout_list = [l.strip() for l in (layouts.group(1) if layouts else "se").split(",") if l.strip()]
    variant_list = [v.strip() for v in (variants.group(1) if variants else "").split(",")]
    variant_list += [""] * (len(layout_list) - len(variant_list))
    return list(zip(layout_list, variant_list))


def status():
    names = catalog()
    print(json.dumps([entry(l, v, names) for l, v in current()]))


def list_all():
    names = catalog()
    # Plain layouts first (alphabetical by name), then their variants.
    keys = sorted(names, key=lambda k: (k[1] != "", names[k].lower()))
    for layout, variant in keys:
        print(json.dumps(entry(layout, variant, names)))


def apply_live(layouts, variants):
    lua = ("hl.dsp.exec_cmd((function() hl.config({ input = { kb_layout = \"%s\", kb_variant = \"%s\" } }) "
           "return \"true\" end)())" % (layouts, variants))
    subprocess.run(["hyprctl", "dispatch", lua], capture_output=True, timeout=5)


def set_rotation(codes):
    pairs = []
    for code in codes:
        layout, _, variant = code.partition(":")
        if not re.fullmatch(r"[a-z0-9_-]+", layout) or (variant and not re.fullmatch(r"[A-Za-z0-9_-]+", variant)):
            sys.exit(f"Not a layout: {code}")
        if (layout, variant) not in pairs:
            pairs.append((layout, variant))
    if not pairs:
        sys.exit("Keep at least one layout")

    layouts = ",".join(l for l, _ in pairs)
    variants = ",".join(v for _, v in pairs)
    names = catalog()
    listed = ", ".join(entry(l, v, names)["name"] for l, v in pairs)
    with open(KEYBOARD_LUA, "w", encoding="utf-8") as f:
        f.write(
            "-- Keyboard layouts in rotation (switch with Super+Shift+Space).\n"
            "-- Written by Quickshell: Control Menu › Setup › Input › Keyboard.\n"
            "-- The first layout is the default. Loaded after input.lua in hyprland.lua.\n"
            f"-- {listed}\n"
            "hl.config({\n"
            "\tinput = {\n"
            f'\t\tkb_layout = "{layouts}",\n'
            f'\t\tkb_variant = "{variants}",\n'
            "\t},\n"
            "})\n"
        )
    apply_live(layouts, variants)
    status()


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "status":
        status()
    elif command == "list":
        list_all()
    elif command == "set":
        set_rotation(sys.argv[2:])
    else:
        sys.exit("Usage: keyboard.py status | list | set <layout[:variant]> ...")
