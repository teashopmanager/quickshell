#!/usr/bin/env python3
"""
bluetooth_backend.py
====================

Purpose:
    Provides a single BlueZ backend for the Quickshell Bluetooth module.
    Reads adapter and device information through bluetoothctl.
    Manages Bluetooth connections, pairing and device discovery.
    Returns JSON responses for communication with QML.

Customization:
    - Change COMMAND_TIMEOUT to adjust command execution limits.
    - Update get_status() to expose additional Bluetooth information.
    - Update get_device_info() to expose additional device properties.
    - Modify the available actions in run_action().

Extending:
    1. Add a function for the new Bluetooth operation.
    2. Register the operation in main().
    3. Expose the operation through BluetoothService.qml.

Removing:
    Remove dependent calls from BluetoothService.qml before deleting
    this file.

Note:
    Requires BlueZ and the bluetoothctl command-line utility.
    Device addresses are used to identify Bluetooth devices.
    Commands are executed without a shell.
    Device discovery is managed separately from status polling.
"""

import json
import subprocess
import sys


# Controls the maximum execution time for Bluetooth commands.
COMMAND_TIMEOUT = 15

# Defines Bluetooth actions that do not require a device address.
ADAPTER_ACTIONS = {
    "on": ("power", "on"),
    "off": ("power", "off"),
    "scan-on": ("scan", "on"),
    "scan-off": ("scan", "off"),
}

# Defines Bluetooth actions that require a device address.
# Each action is a list of bluetoothctl commands run in order.
DEVICE_ACTIONS = {
    "connect": ["connect"],
    "disconnect": ["disconnect"],
    # Pair, trust (so it reconnects automatically) and connect in one step.
    "pair": ["pair", "trust", "connect"],
    "forget": ["remove"],
}


# Executes a bluetoothctl command and returns its standard output.
def bluetoothctl(*args, timeout=COMMAND_TIMEOUT):
    result = subprocess.run(
        ["bluetoothctl", *args],
        capture_output=True,
        text=True,
        timeout=timeout,
        check=False,
    )

    if result.returncode != 0:
        raise RuntimeError(
            result.stderr.strip() or result.stdout.strip() or "Bluetooth command failed"
        )

    return result.stdout.strip()


# Converts a BlueZ yes/no value into a boolean.
def is_enabled(value):
    return value.strip().lower() == "yes"


# Extracts Bluetooth properties from bluetoothctl output.
def parse_properties(output):
    properties = {}

    for line in output.splitlines():
        line = line.strip()

        if ":" not in line:
            continue

        key, value = line.split(":", 1)
        properties[key.strip()] = value.strip()

    return properties


# Returns known Bluetooth devices from BlueZ.
def get_devices(filter_type=None):
    args = ["devices"]

    if filter_type:
        args.append(filter_type)

    devices = []

    for line in bluetoothctl(*args).splitlines():
        if not line.startswith("Device "):
            continue

        parts = line.split(" ", 2)

        if len(parts) != 3:
            continue

        devices.append(
            {
                "address": parts[1],
                "name": parts[2],
            }
        )

    return devices


# Returns detailed information about a Bluetooth device.
def get_device_info(address):
    properties = parse_properties(bluetoothctl("info", address))

    name = properties.get("Name", "")
    alias = properties.get("Alias", "")

    # Prefers a readable device name over its hardware address.
    if name and name.lower() != address.lower():
        display_name = name
    elif alias and alias.lower() != address.lower():
        display_name = alias
    else:
        display_name = "Unknown device"

    return {
        "address": address,
        "name": display_name,
        "paired": is_enabled(properties.get("Paired", "no")),
        "connected": is_enabled(properties.get("Connected", "no")),
        "trusted": is_enabled(properties.get("Trusted", "no")),
        "icon": properties.get("Icon", "bluetooth"),
    }


# Returns the current Bluetooth adapter state.
def get_adapter_status():
    properties = parse_properties(bluetoothctl("show"))

    return {
        "powered": is_enabled(properties.get("Powered", "no")),
        "scanning": is_enabled(properties.get("Discovering", "no")),
    }


# Groups devices: connected, saved (every paired device, connected or not)
# and available (not paired). A connected paired device is in both lists.
def categorize_devices(devices):
    return {
        "connected": [d for d in devices if d["connected"]],
        "saved": [d for d in devices if d["paired"]],
        "available": [d for d in devices if not d["paired"] and not d["connected"]],
    }


# Returns the Bluetooth state used by the Dashboard interface.
def get_status():
    adapter = get_adapter_status()

    # Avoids querying devices when Bluetooth is disabled.
    if not adapter["powered"]:
        return {
            **adapter,
            "connected": [],
            "saved": [],
            "available": [],
        }

    devices = []

    # Retrieves detailed information for known devices.
    for device in get_devices():
        try:
            info = get_device_info(device["address"])
            devices.append(info)
        except (RuntimeError, subprocess.TimeoutExpired):
            continue

    categorized = categorize_devices(devices)

    return {
        **adapter,
        **categorized,
    }


# Executes an adapter or device management action.
def run_action(action, address=None):
    if action in ADAPTER_ACTIONS:
        bluetoothctl(*ADAPTER_ACTIONS[action])

    elif action in DEVICE_ACTIONS:
        if not address:
            raise ValueError("Missing device address")

        for step in DEVICE_ACTIONS[action]:
            bluetoothctl(step, address)

    else:
        raise ValueError(f"Unknown Bluetooth action: {action}")

    return {
        "success": True,
        "message": "Done",
    }


# Dispatches commands from BluetoothService.qml.
def main(args):
    command = args[0] if args else "status"

    if command == "status":
        return get_status()

    if command == "action":
        if len(args) < 2 or len(args) > 3:
            raise ValueError("Invalid action arguments")

        action = args[1]
        address = args[2] if len(args) == 3 else None

        return run_action(action, address)

    raise ValueError(f"Unknown command: {command}")


# Runs the requested command and prints a JSON response.
if __name__ == "__main__":
    try:
        result = main(sys.argv[1:])

        print(json.dumps(result, ensure_ascii=False))

    except (
        OSError,
        RuntimeError,
        ValueError,
        subprocess.TimeoutExpired,
    ) as error:
        print(
            json.dumps(
                {
                    "success": False,
                    "error": str(error),
                },
                ensure_ascii=False,
            )
        )

        sys.exit(1)
