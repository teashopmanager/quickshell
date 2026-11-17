#!/usr/bin/env python3
"""
mouse.py
============================================================

Purpose:
    Mouse and touchpad settings, for Control Menu › Setup › Input › Mouse & touchpad.

Usage:
    mouse.py status              Current settings as JSON (null = not set here)
    mouse.py set <name> <value>  e.g. set speed 0.3, set tap true
    mouse.py reset <name>        Back to input.lua's value

Settings (Hyprland "input" options):
    speed           input.sensitivity                  -1 .. 1   (0 = normal)
    mousescroll     input.scroll_factor                0.1 .. 5  (1 = normal)
    touchpadscroll  input.touchpad.scroll_factor       0.1 .. 5  (1 = normal)
    tap             input.touchpad.tap-to-click        true / false
    clickfinger     input.touchpad.clickfinger_behavior  true = two-finger click
                                                       is a right click
    naturalmouse    input.natural_scroll               true / false (mouse)

Note:
    Saved in ~/.local/state/quickshell/mouse.json and written to
    ~/.config/hypr/config/mouse.lua, which hyprland.lua loads after
    input.lua:  pcall(require, "config.mouse")
    Only the settings you change here are written; the rest stay as in
    input.lua. Applied at once through hyprctl dispatch + hl.config.
============================================================
"""

import json
import os
import subprocess
import sys

STATE = os.path.expanduser("~/.local/state/quickshell/mouse.json")
MOUSE_LUA = os.path.expanduser("~/.config/hypr/config/mouse.lua")

# name -> (path in "input", kind, min, max)
SETTINGS = {
    "speed": (["sensitivity"], "number", -1, 1),
    "mousescroll": (["scroll_factor"], "number", 0.1, 5),
    "touchpadscroll": (["touchpad", "scroll_factor"], "number", 0.1, 5),
    "tap": (["touchpad", "tap-to-click"], "bool", None, None),
    "clickfinger": (["touchpad", "clickfinger_behavior"], "bool", None, None),
    "naturalmouse": (["natural_scroll"], "bool", None, None),
}


def load():
    try:
        with open(STATE, encoding="utf-8") as f:
            data = json.load(f)
        return {k: v for k, v in data.items() if k in SETTINGS}
    except (OSError, ValueError):
        return {}


def lua_value(value):
    if isinstance(value, bool):
        return "true" if value else "false"
    return repr(float(value)).rstrip("0").rstrip(".") if isinstance(value, float) else str(value)


def lua_key(key):
    return key if key.replace("_", "").isalnum() else f'["{key}"]'


def lua_table(state):
    """{"input": {...}} as Lua, nested by the setting paths."""
    tree = {}
    for name, value in state.items():
        node = tree
        path = SETTINGS[name][0]
        for part in path[:-1]:
            node = node.setdefault(part, {})
        node[path[-1]] = value

    def render(node, indent):
        pad = "\t" * indent
        lines = []
        for key, value in node.items():
            if isinstance(value, dict):
                lines.append(f"{pad}{lua_key(key)} = {{")
                lines += render(value, indent + 1)
                lines.append(f"{pad}}},")
            else:
                lines.append(f"{pad}{lua_key(key)} = {lua_value(value)},")
        return lines

    return "{\n\tinput = {\n" + "\n".join(render(tree, 2)) + "\n\t},\n}"


def save(state):
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w", encoding="utf-8") as f:
        json.dump(state, f)
    table = lua_table(state)
    with open(MOUSE_LUA, "w", encoding="utf-8") as f:
        f.write("-- Mouse and touchpad settings.\n"
                "-- Written by Quickshell: Control Menu › Setup › Input › Mouse & touchpad.\n"
                "-- Loaded after input.lua in hyprland.lua; only changed settings are here.\n"
                f"hl.config({table})\n")
    if state:
        flat = " ".join(table.split())
        lua = f"hl.dsp.exec_cmd((function() hl.config({flat}) return \"true\" end)())"
        subprocess.run(["hyprctl", "dispatch", lua], capture_output=True, timeout=5)


def parse(name, raw):
    _, kind, low, high = SETTINGS[name]
    if kind == "bool":
        if raw not in ("true", "false"):
            sys.exit(f"{name}: true or false")
        return raw == "true"
    try:
        value = float(raw)
    except ValueError:
        sys.exit(f"{name}: a number from {low} to {high}")
    return max(low, min(high, value))


if __name__ == "__main__":
    args = sys.argv[1:]
    state = load()
    if args[:1] == ["status"]:
        pass
    elif args[:1] == ["set"] and len(args) == 3 and args[1] in SETTINGS:
        state[args[1]] = parse(args[1], args[2])
        save(state)
    elif args[:1] == ["reset"] and len(args) == 2 and args[1] in SETTINGS:
        state.pop(args[1], None)
        save(state)
    else:
        sys.exit("Usage: mouse.py status | set <name> <value> | reset <name>")
    print(json.dumps({name: state.get(name) for name in SETTINGS}))
