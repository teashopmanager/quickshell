/**
 * System.qml
 * ------------------------------------------------------------
 * Control Menu module with a submenu for session, power and upkeep.
 *
 * RESPONSIBILITY:
 * - Shows a System entry in the Control Menu.
 * - Lock, Suspend, Relaunch, Restart and Shutdown in its submenu.
 * - Update: system packages and firmware, in a terminal.
 * - Clean up: frees disk space, asking before every step.
 * - Runs each action detached, after the menu has closed.
 *
 * HOW TO MODIFY:
 * - Change the commands at the top of this file.
 * - Add a row to rows for another action.
 * - Set "keepOpen": true on a row to keep the menu open.
 * - Change the update and clean-up steps in system/update.sh and
 *   system/cleanup.sh.
 *
 * NOTE:
 * - Lock uses the Quickshell lock screen (lock/Lock.qml) over IPC.
 * - Suspend locks first, so the computer wakes up locked.
 * - Relaunch ends the Hyprland session and returns to the login
 *   screen (GDM). Open programs are closed.
 * - Restart and Shutdown run at once, without confirmation.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰐥"
    // Main text of the entry and the submenu title.
    property string label: "System"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "orange"
    // Secondary text below the label.
    property string description: "Lock, update, clean up, restart and shut down"
    // Extra words that make the entry show up in search.
    property var keywords: ["power", "session", "logout", "reboot", "poweroff", "update", "clean", "ström", "stäng av", "uppdatera"]
    // Commands run by the rows. Each is passed to sh -c.
    readonly property string lockCommand: "qs ipc -p \"$HOME/.config/quickshell\" call lock lock"
    readonly property string suspendCommand: root.lockCommand + "; sleep 0.5; systemctl suspend"
    // Hyprland's Lua config: dispatch takes Lua (hl.dsp.exit()), not "exit".
    readonly property string relaunchCommand: "hyprctl dispatch 'hl.dsp.exit()'"
    readonly property string restartCommand: "systemctl reboot"
    readonly property string shutdownCommand: "systemctl poweroff"
    // Terminal for Update and Clean up (must understand "-e command").
    readonly property string terminal: "kitty"
    readonly property string updateScript: Qt.resolvedUrl("system/update.sh").toString().replace("file://", "")
    readonly property string cleanupScript: Qt.resolvedUrl("system/cleanup.sh").toString().replace("file://", "")
    // Rows shown in the System submenu.
    property var rows: [{
        "icon": "󰌾",
        "label": "Lock",
        "description": "Lock the screen",
        "keywords": ["lock", "lockscreen", "lås"],
        "action": () => {
            return root.run(root.lockCommand);
        }
    }, {
        "icon": "󰒲",
        "label": "Suspend",
        "description": "Lock and go to sleep",
        "keywords": ["sleep", "suspend", "vila", "viloläge"],
        "action": () => {
            return root.run(root.suspendCommand);
        }
    }, {
        "icon": "󰗽",
        "label": "Relaunch",
        "description": "Log out and return to the login screen",
        "keywords": ["logout", "log out", "exit", "hyprland", "logga ut"],
        "action": () => {
            return root.run(root.relaunchCommand);
        }
    }, {
        "icon": "󰜉",
        "label": "Restart",
        "description": "Restart the computer",
        "keywords": ["reboot", "restart", "starta om"],
        "action": () => {
            return root.run(root.restartCommand);
        }
    }, {
        "icon": "󰐥",
        "label": "Shutdown",
        "description": "Turn off the computer",
        "keywords": ["shutdown", "poweroff", "power off", "stäng av"],
        "action": () => {
            return root.run(root.shutdownCommand);
        }
    }, {
        "icon": "\u{F00E2}",
        "label": "Clean up",
        "description": "Free disk space (caches, unused packages, logs, trash)",
        "keywords": ["clean", "cleanup", "cache", "disk", "space", "orphans", "rensa", "städa"],
        "action": () => {
            return root.inTerminal("Clean up", [root.cleanupScript]);
        }
    }, {
        "icon": "\u{F06B0}",
        "label": "Update",
        "description": "System packages and firmware",
        "keywords": ["update", "upgrade", "yay", "pacman", "firmware", "bios", "uppdatera"],
        "rows": [{
            "icon": "\u{F03D6}",
            "label": "System",
            "description": "Packages from the repos and the AUR (yay -Syu)",
            "keywords": ["packages", "pacman", "yay", "aur", "paket"],
            "action": () => {
                return root.inTerminal("System update", [root.updateScript, "system"]);
            }
        }, {
            "icon": "\u{F061A}",
            "label": "Firmware",
            "description": "BIOS, SSD and Thunderbolt updates (fwupd)",
            "keywords": ["firmware", "bios", "uefi", "fwupd", "lvfs"],
            "action": () => {
                return root.inTerminal("Firmware update", [root.updateScript, "firmware"]);
            }
        }]
    }]

    // Runs a shell command independently of Quickshell.
    function run(command) {
        actionProcess.command = ["sh", "-c", command];
        actionProcess.startDetached();
    }

    // Runs a script in a terminal with a window title.
    function inTerminal(title, args) {
        Quickshell.execDetached([root.terminal, "--title", title, "-e"].concat(args));
    }

    // Starts the selected action.
    Process {
        id: actionProcess
    }

}
