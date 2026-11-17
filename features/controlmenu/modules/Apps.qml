/**
 * Apps.qml
 * ------------------------------------------------------------
 * Control Menu module that opens the App Launcher.
 *
 * HOW TO MODIFY:
 * - Change icon, label, description and keywords to adjust
 *   how the entry is displayed and found in search.
 * - Change the command in action() if the launcher's IPC
 *   target is renamed.
 *
 * NOTE:
 * - The App Launcher stays independent; this module only asks
 *   it to open, the same way a Hyprland keybind would.
 * - The Control Menu closes itself before action() runs.
 * - startDetached() runs the IPC call without blocking the menu.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰀻"
    // Main text of the entry.
    property string label: "Apps"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "blue"
    // Secondary text below the label.
    property string description: "Launch an application"
    // Extra words that make the entry show up in search.
    property var keywords: ["launcher", "applications", "programs", "run", "program", "starta"]

    // Called by ControlMenuService when the entry is opened.
    function action() {
        ipcProcess.command = ["qs", "ipc", "call", "launcher", "open"];
        ipcProcess.startDetached();
    }

    // Sends the IPC call to the App Launcher.
    Process {
        id: ipcProcess
    }

}
