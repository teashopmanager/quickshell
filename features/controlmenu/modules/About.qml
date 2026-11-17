/**
 * About.qml
 * ------------------------------------------------------------
 * Control Menu module that opens the About window.
 *
 * HOW TO MODIFY:
 * - Change rows and values in about/AboutWindow.qml and about/about.py.
 * - Change icon, label or tint below.
 *
 * NOTE:
 * - Registered in ControlMenuService.qml (Modules.About + modules list).
 */

import QtQuick
import Quickshell
import "about"

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F02FD}"
    // Main text of the entry.
    property string label: "About"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "brightBlue"
    // Secondary text below the label.
    property string description: "Hardware, software and uptime"
    // Extra words that make the entry show up in search.
    property var keywords: ["about", "system", "info", "fastfetch", "neofetch", "hardware", "specs", "om"]
    // Runs when the entry is chosen.
    property var action: () => {
        return aboutWindow.open();
    }

    // The window itself. Left arrow reopens the Control Menu over IPC.
    AboutWindow {
        id: aboutWindow

        onBackRequested: Quickshell.execDetached(["qs", "ipc", "-p", Quickshell.env("HOME") + "/.config/quickshell", "call", "controlmenu", "open"])
    }

}
