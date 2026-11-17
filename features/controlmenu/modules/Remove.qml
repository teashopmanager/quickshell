/**
 * Remove.qml
 * ------------------------------------------------------------
 * Control Menu module with a submenu for removing software.
 *
 * HOW TO MODIFY:
 * - The windows are the same PackageWindow as Install uses,
 *   with mode: "remove". Change it in install/PackageWindow.qml.
 * - Change the commands in install/install.sh.
 *
 * NOTE:
 * - Like Omarchy's Remove menu.
 * - Packages are removed with sudo pacman -Rns in a terminal,
 *   which asks before removing anything.
 * - Web apps are removed at once, without a terminal.
 * - Each window goes back here with Left, through IPC.
 */

import "./install" as InstallParts
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰆴"
    // Main text of the entry and the submenu title.
    property string label: "Remove"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "red"
    // Secondary text below the label.
    property string description: "Installed packages and web apps"
    // Extra words that make the entry show up in search.
    property var keywords: ["remove", "uninstall", "delete", "pacman", "aur", "webapp", "avinstallera", "ta bort"]

    // Reopens the Control Menu at the Remove submenu.
    function openControlMenu() {
        ipcProcess.command = ["qs", "ipc", "call", "controlmenu", "openAt", "remove"];
        ipcProcess.startDetached();
    }

    // Rows shown in the Remove submenu.
    property var rows: [{
        "icon": "󰏓",
        "label": "Package",
        "description": "Installed packages from the repositories",
        "keywords": ["pacman", "package", "uninstall", "paket"],
        "action": () => {
            return packageWindow.open();
        }
    }, {
        "icon": "󰣇",
        "label": "AUR",
        "description": "Installed AUR packages",
        "keywords": ["aur", "yay", "foreign", "uninstall"],
        "action": () => {
            return aurWindow.open();
        }
    }, {
        "icon": "󰖟",
        "label": "Web App",
        "description": "Web apps you have added",
        "keywords": ["webapp", "web app", "website", "delete"],
        "action": () => {
            return webAppWindow.open();
        }
    }]

    InstallParts.PackageWindow {
        id: packageWindow

        source: "repo"
        mode: "remove"
        onBackRequested: root.openControlMenu()
    }

    InstallParts.PackageWindow {
        id: aurWindow

        source: "aur"
        mode: "remove"
        onBackRequested: root.openControlMenu()
    }

    InstallParts.PackageWindow {
        id: webAppWindow

        source: "webapp"
        mode: "remove"
        onBackRequested: root.openControlMenu()
    }

    Process {
        id: ipcProcess
    }
}
