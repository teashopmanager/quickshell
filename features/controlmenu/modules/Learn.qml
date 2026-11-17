/**
 * Learn.qml
 * ------------------------------------------------------------
 * Control Menu module with a Learn submenu, like Omarchy's Learn.
 *
 * HOW TO MODIFY:
 * - Add a row to rows to add more Learn entries.
 * - Documentation rows open in the browser through EditorService.openUrl().
 * - Change keybindsFile if keybinds.lua lives somewhere else.
 * - Change the window in learn/KeybindsWindow.qml.
 * - Change the rows in learn/KeybindRow.qml.
 *
 * NOTE:
 * - A module with rows and no action() is shown as a submenu.
 * - The module is self-contained: its window lives in learn/.
 * - The Control Menu closes itself before a row's action runs.
 * - Going back from the window reopens the Control Menu at the
 *   Learn submenu through IPC, so this module does not depend
 *   on ControlMenuService directly.
 */

import "../../../services" as Services
import "./keybindings" as Keybindings
import "./learn" as LearnParts
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰑴"
    // Main text of the entry and the submenu title.
    property string label: "Learn"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "magenta"
    // Secondary text below the label.
    property string description: "Keybindings and documentation"
    // Extra words that make the entry show up in search.
    property var keywords: ["help", "docs", "cheatsheet", "hjälp", "lär"]
    // Path to the keybinds file.
    property string keybindsFile: Quickshell.env("HOME") + "/.config/hypr/config/keybinds.lua"
    // Rows shown in the Learn submenu.
    property var rows: [{
        "icon": "󰌌",
        "label": "Keybindings",
        "description": "Every active Hyprland shortcut",
        "keywords": ["keybinds", "shortcuts", "hotkeys", "kortkommandon", "snabbtangenter"],
        "action": () => {
            return keybindsWindow.open();
        }
    }, {
        "icon": "",
        "image": root.asset("hyprland.svg"),
        "label": "Hyprland",
        "description": "wiki.hypr.land",
        "keywords": ["wiki", "docs", "hypr", "compositor"],
        "action": () => {
            return Services.EditorService.openUrl("wiki.hypr.land");
        }
    }, {
        "icon": "",
        "image": root.asset("arch-linux.svg"),
        "label": "Arch",
        "description": "wiki.archlinux.org",
        "keywords": ["wiki", "docs", "archlinux", "pacman", "linux"],
        "action": () => {
            return Services.EditorService.openUrl("wiki.archlinux.org");
        }
    }, {
        "icon": "",
        "image": root.asset("neovim.svg"),
        "label": "Neovim",
        "description": "neovim.io/doc",
        "keywords": ["nvim", "vim", "editor", "docs"],
        "action": () => {
            return Services.EditorService.openUrl("neovim.io/doc/user");
        }
    }, {
        "icon": "󱓷",
        "image": root.asset("quickshell.svg"),
        "label": "Quickshell",
        "description": "quickshell.org/docs/v0.1.0/guide/",
        "keywords": ["qml", "qt", "shell", "docs"],
        "action": () => {
            return Services.EditorService.openUrl("quickshell.org/docs/v0.1.0/guide/");
        }
    }, {
        "icon": "\u{F0349}",
        "label": "Wiki search",
        "description": "Arch Wiki, Hyprland wiki and Quickshell docs",
        "keywords": ["wiki", "arch", "docs", "help", "search", "hjälp"],
        "action": () => {
            return wikiWindow.open();
        }
    }]

    // Reopens the Control Menu at the Learn submenu.
    function openControlMenu() {
        ipcProcess.command = ["qs", "ipc", "call", "controlmenu", "openAt", "learn"];
        ipcProcess.startDetached();
    }

    // Returns the URL of an icon in ~/.config/quickshell/assets/icons/.
    function asset(fileName) {
        return Qt.resolvedUrl("../../../assets/icons/" + fileName);
    }

    // The Keybindings window owned by this module.
    Keybindings.KeybindsWindow {
        id: keybindsWindow

        keybindsFile: root.keybindsFile
        onBackRequested: root.openControlMenu()
    }

    // Sends the IPC call to the Control Menu.
    Process {
        id: ipcProcess
    }

    LearnParts.WikiWindow {
        id: wikiWindow

        onBackRequested: Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", "learn"])
    }

}
