#!/usr/bin/env python3
"""
about.py
============================================================

Purpose:
    Collects system information for the About window and prints it
    as one JSON object. Every value is a ready-to-show string.

Usage:
    about.py            Prints the JSON

Keys:
    user, host, cpu, gpu, display, disk, memory, swap,
    os, kernel, wm, shell, terminal, packages, theme, font,
    osAge, uptime, updated

How to add a value:
    Write a function that returns a string, add it to INFO at the
    bottom, and add a row with the same key in AboutWindow.qml.

Note:
    Every function is wrapped by safe(), so one failing value shows
    as "" instead of breaking the window.
    GPU uses fastfetch; display and WM use hyprctl.
============================================================
"""

import datetime
import glob
import json
import os
import platform
import re
import shutil
import subprocess

CONFIG = os.path.expanduser("~/.config/quickshell")
PACMAN_LOG = "/var/log/pacman.log"


def run(cmd):
    """Runs a command and returns its output, or "" on any error."""
    try:
        return subprocess.run(cmd, capture_output=True, text=True, timeout=5).stdout.strip()
    except Exception:
        return ""


def read(path):
    """Returns the content of a file, or "" if it can't be read."""
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read().strip()
    except Exception:
        return ""


def size(n):
    """Bytes -> "22.66 GiB"."""
    for unit in ["B", "KiB", "MiB", "GiB", "TiB"]:
        if n < 1024 or unit == "TiB":
            return f"{n:.2f} {unit}" if unit != "B" else f"{n} B"
        n /= 1024


def usage(used, total):
    """"22.66 GiB / 62.30 GiB (36%)"."""
    if not total:
        return ""
    return f"{size(used)} / {size(total)} ({round(used / total * 100)}%)"


def version_of(text):
    """First version number in a text, e.g. "0.44.0"."""
    match = re.search(r"\d+(\.\d+)+", text)
    return match.group(0) if match else ""


def meminfo():
    """/proc/meminfo as {key: bytes}."""
    values = {}
    for line in read("/proc/meminfo").splitlines():
        key, _, rest = line.partition(":")
        parts = rest.split()
        if parts:
            values[key] = int(parts[0]) * 1024
    return values


# ------------------------------------------------------------
# Hardware
# ------------------------------------------------------------

def host():
    return read("/sys/class/dmi/id/product_name") or platform.node()


def cpu():
    model = ""
    for line in read("/proc/cpuinfo").splitlines():
        if line.startswith("model name"):
            model = re.sub(r"\s+", " ", line.split(":", 1)[1]).strip()
            break
    cores = os.cpu_count() or 0
    freqs = [int(read(p) or 0) for p in glob.glob("/sys/devices/system/cpu/cpu*/cpufreq/cpuinfo_max_freq")]
    text = f"{model} ({cores})" if cores else model
    if freqs and max(freqs) > 0:
        text += f" @ {max(freqs) / 1_000_000:.2f} GHz"
    return text


def gpu():
    try:
        data = json.loads(run(["fastfetch", "-s", "GPU", "--format", "json"]) or "[]")
        gpus = data[0].get("result") or []
        names = [g.get("name", "") for g in gpus if g.get("name")]
        if names:
            return ", ".join(names)
    except Exception:
        pass
    # Fallback: lspci.
    lines = [l for l in run(["lspci"]).splitlines() if re.search(r"VGA|3D|Display", l)]
    return ", ".join(l.split(": ", 1)[-1] for l in lines)


def display():
    try:
        monitors = json.loads(run(["hyprctl", "monitors", "-j"]) or "[]")
    except Exception:
        return ""
    parts = []
    for m in monitors:
        text = f"{m['width']}x{m['height']} @ {round(m.get('refreshRate', 0))} Hz"
        scale = m.get("scale", 1)
        if scale and scale != 1:
            text += f", {scale:g}x"
        parts.append(text)
    return " · ".join(parts)


def disk():
    total, used, _ = shutil.disk_usage("/")
    fs = ""
    for line in read("/proc/mounts").splitlines():
        fields = line.split()
        if len(fields) > 2 and fields[1] == "/":
            fs = fields[2]
    return usage(used, total) + (f" - {fs}" if fs else "")


def memory():
    m = meminfo()
    total = m.get("MemTotal", 0)
    return usage(total - m.get("MemAvailable", 0), total)


def swap():
    m = meminfo()
    total = m.get("SwapTotal", 0)
    return usage(total - m.get("SwapFree", 0), total) if total else "Off"


# ------------------------------------------------------------
# Software
# ------------------------------------------------------------

def os_name():
    for line in read("/etc/os-release").splitlines():
        if line.startswith("PRETTY_NAME="):
            return line.split("=", 1)[1].strip('"')
    return platform.system()


def kernel():
    return platform.release()


def wm():
    try:
        info = json.loads(run(["hyprctl", "version", "-j"]) or "{}")
        v = info.get("version") or version_of(info.get("tag", ""))
        if v:
            return f"Hyprland {v} (Wayland)"
    except Exception:
        pass
    return os.environ.get("XDG_CURRENT_DESKTOP", "")


def shell():
    output = run(["qs", "--version"])
    v = version_of(output.splitlines()[0]) if output else ""
    return f"Quickshell {v}" if v else "Quickshell"


def terminal():
    # $TERMINAL first, then the first terminal that is installed.
    candidates = [os.environ.get("TERMINAL", ""), "kitty", "ghostty", "foot", "alacritty", "wezterm"]
    for name in candidates:
        name = os.path.basename(name.split()[0]) if name else ""
        if name and shutil.which(name):
            v = version_of(run([name, "--version"]))
            return f"{name} {v}".strip()
    return ""


def packages():
    parts = []
    pacman = run(["pacman", "-Qq"])
    if pacman:
        parts.append(f"{len(pacman.splitlines())} (pacman)")
    if shutil.which("flatpak"):
        flatpak = run(["flatpak", "list", "--app", "--columns=application"])
        if flatpak:
            parts.append(f"{len(flatpak.splitlines())} (flatpak)")
    return ", ".join(parts)


def appearance():
    try:
        with open(os.path.join(CONFIG, "state", "appearance.json"), encoding="utf-8") as f:
            return json.load(f)
    except Exception:
        return {}


def theme():
    value = appearance().get("theme", "")
    if isinstance(value, dict):
        value = value.get("name") or value.get("current") or value.get("palette") or ""
    return str(value)


def font():
    typography = appearance().get("typography", {})
    return str(typography.get("fontFamily", "")) if isinstance(typography, dict) else ""


# ------------------------------------------------------------
# Age / Uptime / Update (from pacman.log)
# ------------------------------------------------------------

def log_date(line):
    """"[2026-10-23T12:34:56+0200] ..." -> datetime (also old "[2019-01-01 12:34]")."""
    match = re.match(r"\[(\d{4}-\d{2}-\d{2})[T ](\d{2}:\d{2})", line)
    if not match:
        return None
    return datetime.datetime.strptime(f"{match.group(1)} {match.group(2)}", "%Y-%m-%d %H:%M")


def plural(n, word):
    return f"{n} {word}" + ("" if n == 1 else "s")


def os_age():
    log = read(PACMAN_LOG)
    first = log_date(log.splitlines()[0]) if log else None
    if not first:
        return ""
    return plural((datetime.datetime.now() - first).days, "day")


def uptime():
    seconds = int(float(read("/proc/uptime").split()[0]))
    days, rest = divmod(seconds, 86400)
    hours, rest = divmod(rest, 3600)
    mins = rest // 60
    parts = []
    if days:
        parts.append(plural(days, "day"))
    if hours:
        parts.append(plural(hours, "hour"))
    parts.append(plural(mins, "min"))
    return ", ".join(parts)


def updated():
    last = None
    for line in read(PACMAN_LOG).splitlines():
        if "starting full system upgrade" in line:
            last = line
    date = log_date(last) if last else None
    if not date:
        return "Never"
    return date.strftime("%A, %B ") + str(date.day) + date.strftime(" %Y at %H:%M")


# ------------------------------------------------------------

INFO = {
    "user": lambda: f"{os.environ.get('USER', '')}@{platform.node()}",
    "host": host,
    "cpu": cpu,
    "gpu": gpu,
    "display": display,
    "disk": disk,
    "memory": memory,
    "swap": swap,
    "os": os_name,
    "kernel": kernel,
    "wm": wm,
    "shell": shell,
    "terminal": terminal,
    "packages": packages,
    "theme": theme,
    "font": font,
    "osAge": os_age,
    "uptime": uptime,
    "updated": updated,
}


def safe(fn):
    try:
        return fn() or ""
    except Exception:
        return ""


print(json.dumps({key: safe(fn) for key, fn in INFO.items()}))
