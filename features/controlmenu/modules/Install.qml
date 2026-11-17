/**
 * Install.qml
 * ------------------------------------------------------------
 * Control Menu module with a submenu for installing software.
 *
 * HOW TO MODIFY:
 * - Change the windows in install/.
 * - Change the commands in install/install.sh.
 * - Add a row to rows for another installer.
 *
 * NOTE:
 * - Like Omarchy's Install menu (Package, AUR, Web App).
 * - Each window goes back here with Left, through IPC.
 */

import "./install" as InstallParts
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰏔"
    // Main text of the entry and the submenu title.
    property string label: "Install"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "green"
    // Secondary text below the label.
    property string description: "Packages, AUR and web apps"
    // Extra words that make the entry show up in search.
    property var keywords: ["install", "package", "pacman", "yay", "aur", "webapp", "installera", "paket"]
    // Rows shown in the Install submenu.
    property var rows: [{
        "icon": "󰏓",
        "label": "Package",
        "description": "Official Arch repositories (pacman)",
        "keywords": ["pacman", "package", "repo", "official", "paket"],
        "action": () => {
            return packageWindow.open();
        }
    }, {
        "icon": "󰣇",
        "label": "AUR",
        "description": "Arch User Repository (yay)",
        "keywords": ["aur", "yay", "community", "user repository"],
        "action": () => {
            return aurWindow.open();
        }
    }, {
        "icon": "󰖟",
        "label": "Web App",
        "description": "Make a website an app in the App Launcher",
        "keywords": ["webapp", "web app", "website", "url", "chromium", "app"],
        "action": () => {
            return webAppWindow.open();
        }
    }]

    // Reopens the Control Menu at the Install submenu.
    function openControlMenu() {
        ipcProcess.command = ["qs", "ipc", "call", "controlmenu", "openAt", "install"];
        ipcProcess.startDetached();
    }

    InstallParts.PackageWindow {
        id: packageWindow

        source: "repo"
        onBackRequested: root.openControlMenu()
    }

    InstallParts.PackageWindow {
        id: aurWindow

        source: "aur"
        onBackRequested: root.openControlMenu()
    }

    InstallParts.WebAppWindow {
        id: webAppWindow

        onBackRequested: root.openControlMenu()
    }

    Process {
        id: ipcProcess
    }

}
