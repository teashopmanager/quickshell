#!/usr/bin/env python3
"""
network_backend.py
==================

Purpose:
    Provides a NetworkManager backend for the Quickshell Network module.
    Reads network state and manages Wi-Fi connections through nmcli.
    Supports cancellation and restoration of previous Wi-Fi connections.
    Returns one JSON object for each command.

Customization:
    - Update status() to expose additional overview information.
    - Update details() to expose additional connection properties.
    - Change CONNECTION_TIMEOUT to adjust connection timeouts.
    - Modify restore() to adjust cancellation behavior.

Extending:
    1. Add a function for the new NetworkManager operation.
    2. Register its command in main().
    3. Expose the operation through NetworkService.qml.

Removing:
    Remove dependent calls from NetworkService.qml before deleting this file.

Note:
    Requires NetworkManager and nmcli; Wi-Fi bitrate additionally uses iw.
    Saved connections are identified by UUID, not display names.
    No shell commands are executed.
    Restoring a connection may briefly interrupt Wi-Fi connectivity.
"""

import json
import signal
import subprocess
import sys


# Controls how long a Wi-Fi connection attempt may run.
CONNECTION_TIMEOUT = 60

# Stores the currently running connection subprocess.
connection_process = None


# Runs an nmcli command and returns its standard output.
def nmcli(*args, check=True):
    result = subprocess.run(
        ["nmcli", *args],
        capture_output=True,
        text=True,
        check=False,
    )

    if check and result.returncode != 0:
        raise RuntimeError(
            result.stderr.strip() or result.stdout.strip() or "nmcli failed"
        )

    return result.stdout.strip()


# Terminates the active connection subprocess on cancellation.
def handle_cancel(signum, frame):
    global connection_process

    if connection_process is not None:
        if connection_process.poll() is None:
            connection_process.terminate()

            try:
                connection_process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                connection_process.kill()
                connection_process.wait()

    sys.exit(130)


# Runs a cancellable nmcli connection command.
def nmcli_connect(*args):
    global connection_process

    connection_process = subprocess.Popen(
        ["nmcli", "--wait", str(CONNECTION_TIMEOUT), *args],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )

    try:
        stdout, stderr = connection_process.communicate(timeout=CONNECTION_TIMEOUT + 5)

        if connection_process.returncode != 0:
            raise RuntimeError(
                stderr.strip() or stdout.strip() or "Wi-Fi connection failed"
            )

        return stdout.strip()

    except subprocess.TimeoutExpired:
        connection_process.terminate()

        try:
            connection_process.communicate(timeout=3)
        except subprocess.TimeoutExpired:
            connection_process.kill()
            connection_process.communicate()

        raise RuntimeError("Wi-Fi connection timed out")

    finally:
        connection_process = None


# Splits terse nmcli output while preserving escaped characters.
def split_nmcli(line):
    fields = []
    current = ""
    escaped = False

    for char in line:
        if escaped:
            current += char
            escaped = False
        elif char == "\\":
            escaped = True
        elif char == ":":
            fields.append(current)
            current = ""
        else:
            current += char

    fields.append(current)
    return fields


# Returns available network devices and their current states.
def devices():
    result = []

    output = nmcli("-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status")

    for line in output.splitlines():
        fields = split_nmcli(line)

        if len(fields) >= 4:
            result.append(
                dict(
                    zip(
                        ("device", "type", "state", "connection"),
                        fields[:4],
                    )
                )
            )

    return result


# Returns saved Wi-Fi profiles and their autoconnect settings.
def saved():
    result = []

    output = nmcli("-t", "-f", "NAME,UUID,TYPE", "connection", "show")

    for line in output.splitlines():
        fields = split_nmcli(line)

        if len(fields) < 3:
            continue

        if fields[2] not in ("wifi", "802-11-wireless"):
            continue

        name, uuid = fields[:2]

        auto = (
            nmcli(
                "-g",
                "connection.autoconnect",
                "connection",
                "show",
                "uuid",
                uuid,
                check=False,
            ).lower()
            == "yes"
        )

        result.append(
            {
                "name": name,
                "uuid": uuid,
                "autoconnect": auto,
            }
        )

    return result


# Lists visible Wi-Fi networks, keeping the strongest result per SSID.
def visible_networks(device):
    output = nmcli(
        "-t",
        "-f",
        "IN-USE,SSID,SIGNAL,SECURITY",
        "device",
        "wifi",
        "list",
        "ifname",
        device,
        "--rescan",
        "no",
        check=False,
    )

    networks = {}

    for line in output.splitlines():
        fields = split_nmcli(line)

        if len(fields) < 4 or not fields[1]:
            continue

        in_use, ssid, strength, security = fields[:4]

        item = {
            "ssid": ssid,
            "signal": int(strength) if strength.isdigit() else 0,
            "security": security,
            "connected": in_use == "*",
        }

        old = networks.get(ssid)

        if (
            old is None
            or item["connected"]
            or (not old["connected"] and item["signal"] > old["signal"])
        ):
            networks[ssid] = item

    return sorted(
        networks.values(),
        key=lambda item: (
            not item["connected"],
            -item["signal"],
            item["ssid"].lower(),
        ),
    )


# Provides the current state used by the network overview page.
def status():
    wifi_enabled = nmcli("-g", "WIFI", "radio").lower() == "enabled"
    available = devices()

    wifi = next(
        (item for item in available if item["type"] == "wifi"),
        None,
    )

    active_wifi = next(
        (
            item
            for item in available
            if item["type"] == "wifi"
            and item["state"].startswith("connected")
            and item["connection"] not in ("", "--")
        ),
        None,
    )

    networks = visible_networks(wifi["device"]) if wifi_enabled and wifi else []

    return {
        "ok": True,
        "wifiEnabled": wifi_enabled,
        "wifiDevice": wifi["device"] if wifi else "",
        "connection": active_wifi["connection"] if active_wifi else "",
        "connectionType": "wifi" if active_wifi else "",
        "networks": networks,
        "savedNetworks": [],
    }


# Reads a device property, returning an empty string if unavailable.
def device_value(device, field):
    return nmcli(
        "-g",
        field,
        "device",
        "show",
        device,
        check=False,
    )


# Returns information about the active Wi-Fi access point.
def active_access_point(device):
    output = nmcli(
        "-t",
        "-f",
        "IN-USE,SSID,SIGNAL,FREQ,SECURITY",
        "device",
        "wifi",
        "list",
        "ifname",
        device,
        check=False,
    )

    for line in output.splitlines():
        fields = split_nmcli(line)

        if len(fields) >= 5 and fields[0] == "*":
            return {
                "signal": fields[2] + "%" if fields[2] else "",
                "frequency": fields[3],
                "security": "Open" if fields[4] == "--" else fields[4],
            }

    return {}


# Reads the Wi-Fi transmit bitrate when iw is available.
def wifi_speed(device):
    try:
        output = subprocess.run(
            ["iw", "dev", device, "link"],
            capture_output=True,
            text=True,
            check=True,
        ).stdout
    except (OSError, subprocess.CalledProcessError):
        return ""

    for line in output.splitlines():
        if line.strip().startswith("tx bitrate:"):
            return " ".join(line.split(":", 1)[1].strip().split()[:2])

    return ""


# Returns detailed information for the selected or active Wi-Fi device.
def details(device=""):
    empty = {
        "device": "",
        "ip": "",
        "gateway": "",
        "dns": [],
        "mac": "",
        "speed": "",
        "signal": "",
        "security": "",
        "frequency": "",
    }

    if not device:
        device = next(
            (
                item["device"]
                for item in devices()
                if item["type"] == "wifi" and item["state"].startswith("connected")
            ),
            "",
        )

    if not device or not device_value(device, "GENERAL.STATE").startswith("100"):
        return empty

    wifi = active_access_point(device)

    return {
        "device": device,
        "ip": ", ".join(device_value(device, "IP4.ADDRESS").splitlines()),
        "gateway": device_value(device, "IP4.GATEWAY"),
        "dns": device_value(device, "IP4.DNS").splitlines(),
        "mac": device_value(device, "GENERAL.HWADDR").replace("\\:", ":"),
        "speed": wifi_speed(device),
        "signal": wifi.get("signal", ""),
        "security": wifi.get("security", ""),
        "frequency": wifi.get("frequency", ""),
    }


# Connects using a saved profile or creates a new Wi-Fi connection.
def connect(ssid, password=""):
    if not ssid:
        raise ValueError("Missing SSID")

    if not password:
        matches = [profile for profile in saved() if profile["name"] == ssid]

        if len(matches) == 1:
            nmcli_connect("connection", "up", "uuid", matches[0]["uuid"])
            return

    command = ["device", "wifi", "connect", ssid]

    if password:
        command += ["password", password]

    nmcli_connect(*command)


# Validates a saved Wi-Fi profile UUID.
def require_uuid(value):
    if not value or not any(profile["uuid"] == value for profile in saved()):
        raise ValueError("Unknown saved Wi-Fi profile UUID")

    return value


# Captures the active Wi-Fi profile before a connection attempt.
def snapshot():
    output = nmcli("-t", "-f", "UUID,TYPE,DEVICE", "connection", "show", "--active")

    for line in output.splitlines():
        fields = split_nmcli(line)

        if len(fields) < 3:
            continue

        uuid, connection_type, device = fields[:3]

        if connection_type in ("wifi", "802-11-wireless") and device not in ("", "--"):
            return {
                "ok": True,
                "uuid": uuid,
                "device": device,
            }

    wifi = next(
        (item["device"] for item in devices() if item["type"] == "wifi"),
        "",
    )

    return {
        "ok": True,
        "uuid": "",
        "device": wifi,
    }


# Cancels the current activation and restores the previous Wi-Fi profile.
def restore(previous_uuid, device):
    if not device or not any(
        item["device"] == device and item["type"] == "wifi" for item in devices()
    ):
        raise ValueError("Unknown Wi-Fi device")

    if previous_uuid:
        require_uuid(previous_uuid)

    # Stops the current or pending activation in NetworkManager.
    # This may temporarily disconnect the Wi-Fi device.
    nmcli("device", "disconnect", device, check=False)

    if previous_uuid:
        # Explicit activation allows reconnecting after device disconnect.
        nmcli_connect(
            "connection",
            "up",
            "uuid",
            previous_uuid,
            "ifname",
            device,
        )
        return "Previous Wi-Fi connection restored"

    return "Wi-Fi connection attempt cancelled"


# Dispatches backend commands and returns JSON-compatible results.
def main(args):
    command = args[0] if args else "status"

    if command == "status":
        return status()

    if command == "snapshot" and len(args) == 1:
        return snapshot()

    if command == "saved":
        return {"ok": True, "items": saved()}

    if command == "details":
        return {
            "ok": True,
            "details": details(args[1] if len(args) > 1 else ""),
        }

    if command == "connect" and len(args) in (2, 3):
        connect(args[1], args[2] if len(args) == 3 else "")

    elif command == "connect-saved" and len(args) == 2:
        nmcli_connect(
            "connection",
            "up",
            "uuid",
            require_uuid(args[1]),
        )

    elif command == "restore" and len(args) == 3:
        return {
            "ok": True,
            "message": restore(args[1], args[2]),
        }

    elif command == "disconnect" and len(args) == 2 and args[1]:
        nmcli("device", "disconnect", args[1])

    elif command == "forget" and len(args) == 2:
        nmcli(
            "connection",
            "delete",
            "uuid",
            require_uuid(args[1]),
        )

    elif command == "autoconnect" and len(args) == 3 and args[2] in ("yes", "no"):
        nmcli(
            "connection",
            "modify",
            "uuid",
            require_uuid(args[1]),
            "connection.autoconnect",
            args[2],
        )

    elif command == "wifi" and len(args) == 2 and args[1] in ("on", "off"):
        nmcli("radio", "wifi", args[1])

    elif command == "scan" and len(args) == 1:
        nmcli("device", "wifi", "rescan")

    else:
        raise ValueError("Invalid command or arguments")

    return {"ok": True, "message": "Done"}


# Registers signal handlers for cancellable connection subprocesses.
signal.signal(signal.SIGTERM, handle_cancel)
signal.signal(signal.SIGINT, handle_cancel)


# Runs the requested command and prints its JSON response.
if __name__ == "__main__":
    try:
        print(json.dumps(main(sys.argv[1:]), ensure_ascii=False))
    except (OSError, RuntimeError, ValueError) as error:
        print(
            json.dumps(
                {"ok": False, "error": str(error)},
                ensure_ascii=False,
            )
        )
        sys.exit(1)
