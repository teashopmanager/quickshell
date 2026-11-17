#!/usr/bin/env python3
"""
power.py
============================================================

Purpose:
    Idle times and the laptop lid, for Control Menu › Setup › Power.

Usage:
    power.py status                 Current settings as JSON
    power.py idle <name> <minutes>  name: screensaver | lock | screenoff | suspend
                                    minutes: 0 = never
    power.py lid <action>           action: suspend | lock | ignore

Idle times:
    Saved in ~/.local/state/quickshell/power.json. hypridle.conf is
    written from them (the first time, the old file is kept as
    hypridle.conf.before-quickshell) and hypridle is restarted if it runs.
    The commands in your current hypridle.conf are kept.

Screensaver:
    The Quickshell screensaver (features/screensaver), started with
    "qs ipc call screensaver start" and closed with "stop" when you come
    back. Skipped while Trigger › Toggle › Screensaver is off (the flag
    ~/.local/state/quickshell/toggles/screensaver-off).

Caffeine:
    Every step (screensaver, lock, screen off, suspend) is skipped while
    Caffeine is on (the flag $XDG_RUNTIME_DIR/quickshell-caffeine), so it
    works even when hypridle misses the systemd-inhibit lock.

Lid:
    A logind setting in /etc/systemd/logind.conf.d/50-quickshell-lid.conf,
    applied at once. Needs this sudoers rule:
        <user> ALL=(root) NOPASSWD: /usr/bin/mkdir -p /etc/systemd/logind.conf.d, /usr/bin/tee /etc/systemd/logind.conf.d/50-quickshell-lid.conf, /usr/bin/systemctl kill -s HUP systemd-logind
============================================================
"""

import json
import os
import re
import shutil
import subprocess
import sys

STATE = os.path.expanduser("~/.local/state/quickshell/power.json")
HYPRIDLE = os.path.expanduser("~/.config/hypr/hypridle.conf")
LID_DIR = "/etc/systemd/logind.conf.d"
LID_FILE = LID_DIR + "/50-quickshell-lid.conf"

DPMS_OFF = "hyprctl dispatch 'hl.dsp.dpms({ action = \"disable\" })'"
QS_IPC = "qs ipc -p ~/.config/quickshell call"
SCREENSAVER_START = f"[ -f ~/.local/state/quickshell/toggles/screensaver-off ] || {QS_IPC} screensaver start"
SCREENSAVER_STOP = f"{QS_IPC} screensaver stop"
# Put in front of every command: nothing happens while Caffeine is on.
CAFFEINE_GUARD = '[ -f "$XDG_RUNTIME_DIR/quickshell-caffeine" ] || '
CAFFEINE_FLAG = "quickshell-caffeine"
DPMS_ON = "hyprctl dispatch 'hl.dsp.dpms({ action = \"enable\" })'"
DEFAULT_COMMANDS = {
    "screensaver": SCREENSAVER_START,
    "lock": "loginctl lock-session",
    "screenoff": DPMS_OFF,
    "suspend": "systemctl suspend",
}
DEFAULT_GENERAL = """general {
    lock_cmd = qs ipc -p ~/.config/quickshell call lock lock
    before_sleep_cmd = loginctl lock-session
    after_sleep_cmd = hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'
}"""


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except OSError:
        return ""


def parse_hypridle(text):
    """general block, and per kind: minutes and on-timeout command."""
    # A block ends at a line that is only "}" (commands may contain braces).
    general = re.search(r"^general\s*\{.*?^\}", text, re.S | re.M)
    found = {}
    for block in re.findall(r"^listener\s*\{(.*?)^\}", text, re.S | re.M):
        timeout = re.search(r"timeout\s*=\s*(\d+)", block)
        command = re.search(r"on-timeout\s*=\s*(.+)", block)
        if not timeout or not command:
            continue
        cmd = command.group(1).strip()
        kind = ("screensaver" if "screensaver" in cmd else
                "lock" if "lock" in cmd else
                "screenoff" if "dpms" in cmd else
                "suspend" if "suspend" in cmd else None)
        if kind and kind not in found:
            found[kind] = {"minutes": max(1, round(int(timeout.group(1)) / 60)), "command": cmd}
    return (general.group(0) if general else DEFAULT_GENERAL), found


def load():
    """Settings: the state file, else what hypridle.conf has now."""
    _, found = parse_hypridle(read(HYPRIDLE))
    state = {kind: found.get(kind, {}).get("minutes", 0) for kind in DEFAULT_COMMANDS}
    try:
        state.update(json.loads(read(STATE)))
    except ValueError:
        pass
    return state


def lid_action():
    match = re.search(r"^HandleLidSwitch\s*=\s*(\w+)", read(LID_FILE), re.M)
    return match.group(1) if match else "suspend"


def status():
    state = load()
    state["lid"] = lid_action()
    print(json.dumps(state))


def write_hypridle(state):
    old = read(HYPRIDLE)
    general, found = parse_hypridle(old)
    if old and not os.path.exists(HYPRIDLE + ".before-quickshell"):
        shutil.copy(HYPRIDLE, HYPRIDLE + ".before-quickshell")

    parts = [
        "# Hypridle configuration",
        "# Written by Quickshell: Control Menu › Setup › Power. Change the times there.",
        "# Your old file is hypridle.conf.before-quickshell.",
        "# Every step is skipped while Caffeine is on ($XDG_RUNTIME_DIR/quickshell-caffeine).",
        "# https://wiki.hypr.land/hypr-ecosystem/user/hypridle/",
        "",
        general,
    ]
    titles = {
        "screensaver": "start the screensaver (skipped if Screensaver is off)",
        "lock": "lock the screen",
        "screenoff": "turn the screens off",
        "suspend": "suspend",
    }
    for kind in ("screensaver", "lock", "screenoff", "suspend"):
        minutes = int(state.get(kind, 0))
        if minutes <= 0:
            continue
        command = found.get(kind, {}).get("command", DEFAULT_COMMANDS[kind])
        # An old screensaver command (e.g. launch.sh) becomes the Quickshell one.
        if kind == "screensaver" and "screensaver start" not in command:
            command = SCREENSAVER_START
        if CAFFEINE_FLAG not in command:
            command = CAFFEINE_GUARD + command
        lines = ["", f"# {minutes} min: {titles[kind]}.", "listener {",
                 f"    timeout = {minutes * 60}", f"    on-timeout = {command}"]
        if kind == "screensaver":
            lines.append(f"    on-resume = {SCREENSAVER_STOP}")
        if kind == "screenoff":
            lines.append(f"    on-resume = {DPMS_ON}")
        lines.append("}")
        parts += lines
    with open(HYPRIDLE, "w", encoding="utf-8") as f:
        f.write("\n".join(parts) + "\n")

    # Restart hypridle so it reads the file (only if it runs: Idle actions may be off).
    if subprocess.run(["pgrep", "-x", "hypridle"], capture_output=True).returncode == 0:
        subprocess.run(["pkill", "-x", "hypridle"])
        subprocess.Popen(["setsid", "-f", "hypridle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def set_idle(kind, minutes):
    if kind not in DEFAULT_COMMANDS:
        sys.exit(f"Unknown setting: {kind}")
    state = load()
    state[kind] = max(0, int(minutes))
    os.makedirs(os.path.dirname(STATE), exist_ok=True)
    with open(STATE, "w", encoding="utf-8") as f:
        json.dump({k: state[k] for k in DEFAULT_COMMANDS}, f)
    write_hypridle(state)
    status()


def set_lid(action):
    if action not in ("suspend", "lock", "ignore"):
        sys.exit("Lid action: suspend, lock or ignore")
    text = (f"# Written by Quickshell: Control Menu › Setup › Power.\n[Login]\n"
            f"HandleLidSwitch={action}\nHandleLidSwitchExternalPower={action}\n")
    sudo = lambda *cmd: subprocess.run(["sudo", "-n", *cmd], input=None, capture_output=True, text=True)
    sudo("mkdir", "-p", LID_DIR)
    result = subprocess.run(["sudo", "-n", "tee", LID_FILE], input=text, capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit("Not allowed - add the sudoers rule from power.py")
    sudo("systemctl", "kill", "-s", "HUP", "systemd-logind")
    status()


if __name__ == "__main__":
    args = sys.argv[1:]
    if args[:1] == ["status"]:
        status()
    elif args[:1] == ["idle"] and len(args) == 3 and args[2].isdigit():
        set_idle(args[1], args[2])
    elif args[:1] == ["lid"] and len(args) == 2:
        set_lid(args[1])
    else:
        sys.exit("Usage: power.py status | idle <screensaver|lock|screenoff|suspend> <minutes> | lid <suspend|lock|ignore>")
