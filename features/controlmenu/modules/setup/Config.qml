/**
 * Config.qml
 * ------------------------------------------------------------
 * Control Menu module inside Setup with one row per config folder.
 *
 * HOW TO MODIFY:
 * - ADD A FOLDER: add a line to folders below
 *   ([glyph, label, folder under $HOME, search words]).
 * - Change the editor in services/EditorService.qml (editorCommand).
 *
 * NOTE:
 * - A module with rows and no action() is shown as a submenu.
 * - Folders are opened with EditorService.openFile(), like the old
 *   "Config folder" rows: the editor gets the folder as its argument.
 * - Routes: setup.config.hyprland-config, setup.config.quickshell-config
 */

import "../../../../services" as Services
import QtQuick
import Quickshell

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F107B}"
    // Main text of the entry and the submenu title.
    property string label: "Config"
    // Secondary text below the label.
    property string description: "Config folders"
    // Extra words that make the entry show up in search.
    property var keywords: ["config", "dotfiles", "hypr", "hyprland", "quickshell", "qs", "folder", "konfiguration", "mapp"]
    // Config folders: [glyph, label, folder under $HOME, search words].
    readonly property var folders: [
    ["", "Hyprland config", ".config/hypr", ["hypr", "hyprland", "lua", "wm", "keybinds"]], 
    ["\u{F0B9A}", "Quickshell config", ".config/quickshell", ["qs", "qml", "shell", "bar", "theme"]],
    ["", "Neovim config", ".config/nvim", ["nvim", "neovim", "lua"]]]
    // One row per folder.
    readonly property var rows: root.folders.map((folder) => {
        return {
            "icon": folder[0],
            "label": folder[1],
            "description": "~/" + folder[2],
            "keywords": folder[3],
            "action": () => {
                return Services.EditorService.openFile(Quickshell.env("HOME") + "/" + folder[2]);
            }
        };
    })
}
