#!/usr/bin/env python3
"""
display.py
============================================================

Purpose:
    Screen settings, for Control Menu › Setup › Display.

Usage:
    display.py status                              Every screen as JSON
    display.py apply <output> <mode> <position> <scale> [off]
                                                   Change a screen now (not saved)
    display.py save <output> <mode> <position> <scale> [off]
                                                   Save it for next time

    mode:     2880x1800@120.00   position: 0x0   scale: 2
    off:      the word "off" turns the screen off

Note:
    Saved in ~/.local/state/quickshell/display.json and written to
    ~/.config/hypr/config/display.lua, which hyprland.lua loads after
    monitors.lua:  pcall(require, "config.display")
    Settings are per screen name (eDP-1, DP-1, ...), so each screen keeps
    its own settings whenever it is connected. Screens without saved
    settings use monitors.lua (e.g. its "preferred, auto" fallback).
    Display.qml only saves after you keep a change; otherwise it puts the
    old settings back after 15 seconds.
============================================================
"""

import json
import os
import re
import subprocess
import sys
import time

STATE = os.path.expanduser("~/.local/state/quickshell/display.json")
DISPLAY_LUA = os.path.expanduser("~/.config/hypr/config/display.lua")


def monitors():
    try:
        out = subprocess.run(["hyprctl", "monitors", "all", "-j"], capture_output=True, text=True, timeout=5).stdout
        return json.loads(out or "[]")
    except Exception:
        return []


def status():
    result = []
    for m in monitors():
        modes = []
        for mode in m.get("availableModes", []):
            clean = mode.removesuffix("Hz")
            if clean not in modes:
                modes.append(clean)
        scale = m.get("scale", 1) or 1
        result.append({
            "name": m["name"],
            "description": " ".join(filter(None, [m.get("make", ""), m.get("model", "")])).strip() or m.get("description", ""),
            "mode": f'{m["width"]}x{m["height"]}@{m.get("refreshRate", 60):.2f}',
            "width": m["width"],
            "height": m["height"],
            "refresh": round(m.get("refreshRate", 60)),
            "scale": scale,
            "x": m.get("x", 0),
            "y": m.get("y", 0),
            # Size in the layout, used to place screens next to each other.
            "logicalWidth": round(m["width"] / scale),
            "logicalHeight": round(m["height"] / scale),
            "disabled": bool(m.get("disabled", False)),
            "modes": modes,
        })
    print(json.dumps(result))


def spec(args):
    """[output, mode, position, scale, (off)] -> a checked dict."""
    if len(args) not in (4, 5):
        sys.exit("Need: <output> <mode> <position> <scale> [off]")
    output, mode, position, scale = args[:4]
    if not re.fullmatch(r"[A-Za-z0-9-]+", output):
        sys.exit(f"Not a screen name: {output}")
    if not re.fullmatch(r"\d+x\d+(@[\d.]+)?|preferred|highres|highrr", mode):
        sys.exit(f"Not a mode: {mode}")
    if not re.fullmatch(r"-?\d+x-?\d+|auto", position):
        sys.exit(f"Not a position: {position}")
    try:
        scale_value = float(scale)
    except ValueError:
        sys.exit(f"Not a scale: {scale}")
    if not 0.5 <= scale_value <= 4:
        sys.exit("Scale must be between 0.5 and 4")
    return {"output": output, "mode": mode, "position": position,
            "scale": scale_value, "disabled": len(args) == 5 and args[4] == "off"}


def lua(s):
    if s["disabled"]:
        return f'hl.monitor({{ output = "{s["output"]}", disabled = true }})'
    scale = repr(s["scale"]).removesuffix(".0")
    return (f'hl.monitor({{ output = "{s["output"]}", mode = "{s["mode"]}", '
            f'position = "{s["position"]}", scale = {scale} }})')


def apply(s):
    command = f'hl.dsp.exec_cmd((function() {lua(s)} return "true" end)())'
    subprocess.run(["hyprctl", "dispatch", command], capture_output=True, timeout=5)
    time.sleep(0.6)  # let the screen settle before reading it back
    status()


def save(s):
    try:
        with open(STATE, encoding="utf-8") as f:
            saved = json.load(f)
    except (OSError, ValueError):
        saved = {}
    saved[s["output"]] = s
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w", encoding="utf-8") as f:
        json.dump(saved, f, indent=1)
    lines = [
        "-- Screen settings, one line per screen.",
        "-- Written by Quickshell: Control Menu › Setup › Display.",
        "-- Loaded after monitors.lua in hyprland.lua, so these win for these screens.",
    ]
    lines += [lua(v) for v in saved.values()]
    with open(DISPLAY_LUA, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    status()


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["status"]:
        status()
    elif args[:1] == ["apply"]:
        apply(spec(args[1:]))
    elif args[:1] == ["save"]:
        save(spec(args[1:]))
    else:
        sys.exit("Usage: display.py status | apply ... | save ...")
