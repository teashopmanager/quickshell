#!/usr/bin/env python3
"""
apps.py
=======

Purpose:
    Discovers installed applications from XDG application directories.
    Reads and filters .desktop files and launches selected applications.
    Communicates with AppService.qml through JSON responses.

Customization:
    - Modify desktop_dirs() to change application search directories.
    - Update applications() to customize application filtering.
    - Modify launch() to change how applications are started.
    - Change the terminal command in launch() to use another terminal.
    - Update main() to modify supported commands or JSON responses.

Extending:
    1. Add new application fields in applications().
    2. Update AppService.qml to use the additional fields.
    3. Modify launch() if additional launch behavior is required.
    4. Update AppLauncher.qml or AppItem.qml to display new information.

Removing:
    Remove unused application fields from applications() and AppService.qml.
    Remove corresponding UI bindings before deleting application fields.
    Remove this script only when AppService.qml no longer depends on it.

Note:
    Requires Python 3 and uses only standard library modules.
    Applications are discovered from XDG .desktop files.
    Hidden and unavailable applications are excluded.
    Applications are launched without invoking a shell.
    AppService.qml handles fuzzy searching and result ranking.
    This script runs once per command and does not contain a polling loop.
"""

import configparser
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
from pathlib import Path


# Returns application directories defined by the XDG specification.
def desktop_dirs():
    # Get the user's home directory.
    home = Path.home()

    # Add the user-specific application directory.
    roots = [Path(os.environ.get("XDG_DATA_HOME", home / ".local/share"))]

    # Add system-wide application directories.
    roots += [
        Path(directory)
        for directory in os.environ.get(
            "XDG_DATA_DIRS", "/usr/local/share:/usr/share"
        ).split(":")
        if directory
    ]

    # Return the applications subdirectory for each XDG data directory.
    return [root / "applications" for root in roots]


# Discovers visible applications from installed .desktop files.
def applications():
    found = {}

    # Detect the current desktop environment.
    desktop = os.environ.get("XDG_CURRENT_DESKTOP", "Hyprland").lower().split(":")

    # Search each XDG application directory.
    for directory in desktop_dirs():
        if not directory.is_dir():
            continue

        # Find .desktop files, including files in subdirectories.
        for path in sorted(directory.rglob("*.desktop")):
            # Generate an application ID from its relative path.
            key = str(path.relative_to(directory)).replace("/", "-")

            # Higher-priority directories override lower-priority entries.
            if key in found:
                continue

            found[key] = None

            # Configure the parser to preserve desktop entry key names.
            cfg = configparser.ConfigParser(interpolation=None, strict=False)
            cfg.optionxform = str

            try:
                # Read the application's desktop entry.
                cfg.read(path, encoding="utf-8")
                entry = cfg["Desktop Entry"]

                # Exclude hidden entries and non-application files.
                if (
                    entry.get("Type", "") != "Application"
                    or entry.getboolean("Hidden", fallback=False)
                    or entry.getboolean("NoDisplay", fallback=False)
                ):
                    continue

                # Read desktop environment visibility restrictions.
                only = entry.get("OnlyShowIn", "").lower().split(";")
                not_in = entry.get("NotShowIn", "").lower().split(";")

                # Exclude applications intended for other desktops.
                if entry.get("OnlyShowIn") and not any(
                    environment in only for environment in desktop
                ):
                    continue

                # Exclude applications disabled for the current desktop.
                if any(environment in not_in for environment in desktop):
                    continue

                # Check whether the required executable is available.
                binary = entry.get("TryExec", "")

                if binary and not (
                    Path(binary).exists() if "/" in binary else shutil.which(binary)
                ):
                    continue

                # Read the application's name and launch command.
                name = entry.get("Name", "").strip()
                command = entry.get("Exec", "").strip()

                # Ignore applications without a name or launch command.
                if not name or not command:
                    continue

                # Store the application information used by AppService.qml.
                found[key] = {
                    "id": key,
                    "name": name,
                    "icon": entry.get("Icon", "application-x-executable"),
                    "keywords": entry.get("Keywords", "").replace(";", " "),
                    "path": str(path),
                }

            except (OSError, ValueError, KeyError, configparser.Error):
                # Skip invalid or unreadable desktop entries.
                continue

    # Return visible applications sorted alphabetically by name.
    return sorted(
        (application for application in found.values() if application),
        key=lambda application: application["name"].casefold(),
    )


# Launches an application using its .desktop file.
def launch(path):
    # Resolve the selected desktop file path.
    target = Path(path).resolve()

    # Build a list of applications allowed to be launched.
    allowed = {
        Path(application["path"]).resolve(): application
        for application in applications()
    }

    # Reject applications not present in the visible application list.
    if target not in allowed:
        raise ValueError("Application is not in the visible application list")

    # Read the selected application's desktop entry.
    cfg = configparser.ConfigParser(interpolation=None)
    cfg.optionxform = str
    cfg.read(target, encoding="utf-8")

    entry = cfg["Desktop Entry"]

    # Split the desktop entry launch command into arguments.
    argv = shlex.split(entry["Exec"])
    expanded = []

    # Process desktop entry field codes.
    for part in argv:
        # Expand the application icon argument.
        if part == "%i":
            if entry.get("Icon"):
                expanded += ["--icon", entry["Icon"]]
            continue

        # Ignore file and URL placeholders.
        if part in ("%f", "%F", "%u", "%U"):
            continue

        # Expand supported application name and desktop file placeholders.
        part = (
            part.replace("%%", "\x00")
            .replace("%c", entry.get("Name", ""))
            .replace("%k", str(target))
        )

        # Remove unsupported placeholders and restore literal percent signs.
        part = re.sub(r"%[a-zA-Z]", "", part).replace("\x00", "%")

        if part:
            expanded.append(part)

    # Prevent launching an empty command.
    if not expanded:
        raise ValueError("Empty launch command")

    # Open terminal applications inside Kitty.
    if entry.getboolean("Terminal", fallback=False):
        expanded = ["kitty", "-e"] + expanded

    # Start the application without invoking a shell.
    subprocess.Popen(
        expanded,
        start_new_session=True,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )

    # Return the launched application's name.
    return {"launched": entry.get("Name", "")}


# Handles command-line arguments and prints JSON responses.
def main():
    try:
        # Return installed applications when called with "list".
        if sys.argv[1:] == ["list"]:
            result = applications()

        # Launch the selected desktop file when called with "launch".
        elif len(sys.argv) == 3 and sys.argv[1] == "launch":
            result = launch(sys.argv[2])

        else:
            raise ValueError("Usage: apps.py list | launch PATH")

        # Return a successful JSON response to AppService.qml.
        print(json.dumps({"success": True, "data": result, "error": ""}), flush=True)

    except Exception as error:
        # Return a JSON error response when a command fails.
        print(
            json.dumps({"success": False, "data": None, "error": str(error)}),
            flush=True,
        )

        sys.exit(1)


# Executes the application backend when launched directly.
if __name__ == "__main__":
    main()
