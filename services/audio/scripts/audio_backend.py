#!/usr/bin/env python3
"""
Audio Backend for Quickshell
============================

Purpose:
    Controls system and application audio using pactl.
    Reads available media metadata using playerctl (MPRIS).
    Remembers manually assigned stream-to-title mappings.
    Returns JSON responses consumed by AudioService.qml.

Customization:
    - Adjust device fields in get_devices().
    - Adjust application stream fields in get_applications().
    - Adjust MPRIS fields in get_media_players().
    - Modify the status response in status().

Extending:
    1. Implement a new audio operation.
    2. Add its command to main().
    3. Update AudioService.qml to expose new response fields.

Removing:
    Remove unused commands only after checking AudioService.qml.
    Keep command names and JSON response format synchronized.

Note:
    Requires pactl for audio controls.
    playerctl is optional and used only for MPRIS metadata.
    MPRIS cannot reliably associate multiple browser streams with tabs.
    Manual mappings use PulseAudio stream indices and are invalidated
    when the associated stream disappears or changes identity.
"""

import json
import os
from pathlib import Path
import re
import subprocess
import sys


# Persists assignments across short-lived CLI invocations.
CACHE_DIR = (
    Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache"))) / "quickshell"
)
CACHE_FILE = CACHE_DIR / "audio_stream_titles.json"


# Runs a pactl command and returns its output, raising an error on failure.
def pactl(*args):
    result = subprocess.run(
        ["pactl", *args],
        capture_output=True,
        text=True,
    )

    if result.returncode:
        raise RuntimeError(result.stderr.strip() or "pactl failed")

    return result.stdout.strip()


# Reads the default output or input volume percentage.
def get_volume(kind):
    target = "@DEFAULT_SINK@" if kind == "output" else "@DEFAULT_SOURCE@"

    output = pactl(
        "get-sink-volume" if kind == "output" else "get-source-volume",
        target,
    )

    match = re.search(r"(\d+)%", output)

    return int(match.group(1)) if match else 0


# Checks whether the default output or input is muted.
def get_mute(kind):
    target = "@DEFAULT_SINK@" if kind == "output" else "@DEFAULT_SOURCE@"

    output = pactl(
        "get-sink-mute" if kind == "output" else "get-source-mute",
        target,
    )

    return output.lower().endswith("yes")


# Returns the internal name of the default output or input device.
def get_default(kind):
    info = pactl("info")

    label = "Default Sink:" if kind == "output" else "Default Source:"

    for line in info.splitlines():
        if line.startswith(label):
            return line.split(":", 1)[1].strip()

    return ""


# Lists active application audio streams and their available metadata.
def get_applications():
    streams = json.loads(pactl("-f", "json", "list", "sink-inputs"))

    applications = []

    for stream in streams:
        properties = stream.get("properties") or {}

        name = (
            properties.get("application.name")
            or properties.get("application.process.binary")
            or properties.get("media.name")
            or "Unknown application"
        )

        percentages = [
            channel.get("value_percent", "0%")
            for channel in (stream.get("volume") or {}).values()
            if isinstance(channel, dict)
        ]

        volume = (
            int(float(percentages[0].replace("%", "").strip())) if percentages else 0
        )

        applications.append(
            {
                "id": stream["index"],
                "name": name,
                "volume": volume,
                "muted": stream.get("mute", False),
                "mediaName": properties.get("media.name") or "",
                "mediaRole": properties.get("media.role") or "",
                "processId": properties.get("application.process.id") or "",
                "clientId": properties.get("client.id") or "",
                "nodeName": properties.get("node.name") or "",
                "iconName": properties.get("application.icon_name") or "",
                "mediaTitle": "",
                "mediaArtist": "",
                "mediaSource": "",
            }
        )

    return applications


# Reads MPRIS metadata for currently available media players.
def get_media_players():
    try:
        result = subprocess.run(
            ["playerctl", "-l"],
            capture_output=True,
            text=True,
            timeout=3,
            check=False,
        )

    except (FileNotFoundError, subprocess.TimeoutExpired):
        return []

    if result.returncode != 0:
        return []

    players = []

    for player in result.stdout.splitlines():
        player = player.strip()

        if not player:
            continue

        try:
            metadata = subprocess.run(
                [
                    "playerctl",
                    "-p",
                    player,
                    "metadata",
                    "--format",
                    ("{{title}}\n" "{{artist}}\n" "{{album}}\n" "{{mpris:trackid}}"),
                ],
                capture_output=True,
                text=True,
                timeout=3,
                check=False,
            )

            if metadata.returncode != 0:
                continue

            lines = metadata.stdout.splitlines()
            lines += [""] * max(0, 4 - len(lines))

            status_result = subprocess.run(
                ["playerctl", "-p", player, "status"],
                capture_output=True,
                text=True,
                timeout=3,
                check=False,
            )

            players.append(
                {
                    "id": player,
                    "name": player.split(".instance", 1)[0],
                    "title": lines[0].strip(),
                    "artist": lines[1].strip(),
                    "album": lines[2].strip(),
                    "trackId": lines[3].strip(),
                    "status": (
                        status_result.stdout.strip()
                        if status_result.returncode == 0
                        else ""
                    ),
                }
            )

        except (FileNotFoundError, subprocess.TimeoutExpired):
            continue

    return players


# Reads saved title assignments and ignores invalid cache data.
def load_title_cache():
    try:
        data = json.loads(CACHE_FILE.read_text(encoding="utf-8"))

        return data if isinstance(data, dict) else {}

    except (OSError, ValueError):
        return {}


# Writes title assignments atomically to avoid partial cache files.
def save_title_cache(cache):
    CACHE_DIR.mkdir(parents=True, exist_ok=True)

    temporary = CACHE_FILE.with_suffix(".tmp")

    temporary.write_text(
        json.dumps(cache, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    temporary.replace(CACHE_FILE)


# Identifies an audio stream using its available process metadata.
def stream_identity(application):
    return {
        "name": str(application["name"]),
        "processId": str(application["processId"]),
        "clientId": str(application["clientId"]),
        "nodeName": str(application["nodeName"]),
    }


# Checks whether an MPRIS player belongs to the same application.
def player_matches_application(player, application):
    player_name = player["name"].lower().replace("-", "").replace(" ", "")

    app_name = application["name"].lower().replace("-", "").replace(" ", "")

    binary_name = application["nodeName"].lower().replace("-", "").replace(" ", "")

    return player_name in {app_name, binary_name} or (
        player_name == "spotify" and "spotify" in app_name
    )


# Attaches saved titles and unambiguous automatic MPRIS metadata.
def attach_media_titles(applications, players):
    cache = load_title_cache()

    current = {str(app["id"]): app for app in applications}

    updated = {}

    # Keep manual assignments only for matching, existing streams.
    for stream_id, record in cache.items():
        app = current.get(stream_id)

        if not app or not isinstance(record, dict):
            continue

        if record.get("identity") != stream_identity(app):
            continue

        if not isinstance(record.get("title"), str):
            continue

        if not record["title"]:
            continue

        if record.get("source") != "manual":
            continue

        updated[stream_id] = record

        app["mediaTitle"] = record["title"]
        app["mediaArtist"] = record.get("artist", "")
        app["mediaSource"] = "manual"

    # Only associate MPRIS metadata when the match is unambiguous.
    for app in applications:
        if app["mediaTitle"]:
            continue

        siblings = [
            other
            for other in applications
            if other["name"].lower() == app["name"].lower()
        ]

        matches = [
            player
            for player in players
            if (player["title"] and player_matches_application(player, app))
        ]

        if len(siblings) == 1 and len(matches) == 1:
            app["mediaTitle"] = matches[0]["title"]
            app["mediaArtist"] = matches[0]["artist"]
            app["mediaSource"] = "mpris"

    # Remove stale assignments from the cache.
    if updated != cache:
        save_title_cache(updated)

    return applications


# Manually assigns a title to an existing audio stream.
def assign_media_title(stream_id, title):
    applications = get_applications()

    app = next(
        (item for item in applications if str(item["id"]) == str(stream_id)),
        None,
    )

    if app is None:
        raise ValueError("Audio stream not found")

    if not title.strip():
        raise ValueError("Media title cannot be empty")

    cache = load_title_cache()

    cache[str(stream_id)] = {
        "identity": stream_identity(app),
        "title": title.strip(),
        "artist": "",
        "source": "manual",
    }

    save_title_cache(cache)


# Clears a manually assigned title for a stream.
def clear_media_title(stream_id):
    cache = load_title_cache()

    cache.pop(str(stream_id), None)

    save_title_cache(cache)


# Sets an application stream volume, clamped to 0–100%.
def set_application_volume(stream_id, volume):
    volume = max(0, min(100, int(volume)))

    pactl(
        "set-sink-input-volume",
        str(stream_id),
        f"{volume}%",
    )


# Toggles mute for a specific application stream.
def toggle_application_mute(stream_id):
    pactl(
        "set-sink-input-mute",
        str(stream_id),
        "toggle",
    )


# Returns a short tag telling where a device sits: USB, Bluetooth, GPU or CPU.
# HOW TO MODIFY: change the returned strings to rename the tags.
# ADD A TAG: add a rule before the final return.
# NOTE: "" means unknown (virtual devices, filters); the UI shows nothing then.
def device_tag(name, properties):
    bus = properties.get("device.bus", "")
    text = " ".join(
        [
            name,
            properties.get("alsa.card_name", ""),
            properties.get("device.profile.name", ""),
        ]
    ).lower()

    if bus == "usb":
        return "USB"
    if bus == "bluetooth" or "bluez" in text:
        return "Bluetooth"
    if "hdmi" in text:
        return "GPU · HDMI/DP"
    if bus == "pci" and "iec958" in text:
        return "CPU · S/PDIF"
    if bus == "pci" and "analog" in text:
        return "CPU · 3.5 mm"
    if bus == "pci":
        return "CPU"
    return ""


# Lists output or input devices and marks the system default.
def get_devices(kind):
    category = "sinks" if kind == "output" else "sources"

    data = json.loads(pactl("-f", "json", "list", category))

    default = get_default(kind)

    devices = []

    for item in data:
        name = item.get("name", "")
        # Skip "Monitor of ..." sources: they share volume and mute with the speakers.
        if name.endswith(".monitor"):
            continue

        properties = item.get("properties") or {}

        description = (
            properties.get("device.description") or item.get("description") or name
        )

        devices.append(
            {
                "name": name,
                "description": description,
                "tag": device_tag(name, properties),
                "default": name == default,
            }
        )

    return devices


# Collects system audio state into a JSON-compatible response.
def status():
    applications = get_applications()
    players = get_media_players()

    return {
        "ok": True,
        "output": {
            "volume": get_volume("output"),
            "muted": get_mute("output"),
            "device": get_default("output"),
        },
        "input": {
            "volume": get_volume("input"),
            "muted": get_mute("input"),
            "device": get_default("input"),
        },
        "outputs": get_devices("output"),
        "inputs": get_devices("input"),
        "applications": attach_media_titles(applications, players),
        "mediaPlayers": players,
    }


# Parses command-line arguments and executes the requested operation.
def main():
    args = sys.argv[1:]

    if not args or args[0] == "status":
        return status()

    command = args[0]

    if command == "volume" and len(args) == 3:
        kind = args[1]

        if kind not in ("output", "input"):
            raise ValueError("Invalid audio type")

        volume = max(0, min(100, int(args[2])))

        target = "@DEFAULT_SINK@" if kind == "output" else "@DEFAULT_SOURCE@"

        action = "set-sink-volume" if kind == "output" else "set-source-volume"

        pactl(action, target, f"{volume}%")

    elif command == "mute" and len(args) == 2:
        kind = args[1]

        if kind not in ("output", "input"):
            raise ValueError("Invalid audio type")

        target = "@DEFAULT_SINK@" if kind == "output" else "@DEFAULT_SOURCE@"

        action = "set-sink-mute" if kind == "output" else "set-source-mute"

        pactl(action, target, "toggle")

    elif command == "device" and len(args) == 3:
        kind = args[1]

        if kind == "output":
            pactl("set-default-sink", args[2])

        elif kind == "input":
            pactl("set-default-source", args[2])

        else:
            raise ValueError("Invalid audio type")

    elif command == "app-volume" and len(args) == 3:
        set_application_volume(args[1], args[2])

    elif command == "app-mute" and len(args) == 2:
        toggle_application_mute(args[1])

    elif command == "app-title" and len(args) >= 3:
        assign_media_title(args[1], " ".join(args[2:]))

    elif command == "app-title-clear" and len(args) == 2:
        clear_media_title(args[1])

    else:
        raise ValueError("Invalid command")

    return status()


# Executes the CLI and returns JSON status or error information.
if __name__ == "__main__":
    try:
        print(json.dumps(main(), ensure_ascii=False))

    except (
        OSError,
        RuntimeError,
        ValueError,
        json.JSONDecodeError,
    ) as error:
        print(json.dumps({"ok": False, "error": str(error)}))
        sys.exit(1)
