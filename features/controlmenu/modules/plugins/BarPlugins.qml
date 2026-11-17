/**
 * BarPlugins.qml
 * ------------------------------------------------------------
 * Submenu Style › Bar › Plugins: every bar module in one list, with a switch
 * that shows whether it is on the bar.
 *
 * HOW TO MODIFY:
 * - Change where enabled modules land in enable() in bar/BarEditor.qml.
 * - A new module shows up here by itself: add a folder with a
 *   Module.qml in bar/modules/.
 *
 * NOTE:
 * - keepOpen: the menu stays open and the switches update at once.
 * - After turning one on, use Style › Bar › Edit layout to drag it into place.
 * - searchable: false: module rows only show when searching inside
 *   Plugins, not from the root.
 */

import "../../../../bar" as TopBar
import QtQuick
import Quickshell

Scope {
    id: root

    // Glyph shown in the entry's icon box and on every module row.
    property string icon: "\u{F0431}"
    // Main text of the entry and the submenu title.
    property string label: "Plugins"
    // Modules on the bar now: name -> {name, side, group}.
    readonly property var used: TopBar.BarEditor.usedModules.reduce((map, entry) => {
        map[entry.name] = entry;
        return map;
    }, {
    })
    // Every module name, on the bar or not, sorted.
    readonly property var names: Object.keys(root.used).concat(TopBar.BarEditor.unusedModules).sort()
    // Secondary text below the label.
    property string description: Object.keys(root.used).length + " of " + root.names.length + " modules on the bar"
    // Extra words that make the entry show up in search.
    property var keywords: ["bar", "module", "plugin", "widget", "enable", "disable", "add", "remove", "lägg till", "ta bort"]
    // One row per module, with a switch.
    property var rows: root.names.map((name) => {
        const entry = root.used[name];
        return {
            "icon": root.icon,
            "label": root.pretty(name),
            "description": TopBar.BarEditor.describe(name) + (entry ? "  ·  " + entry.side + ", group " + (entry.group + 1) : ""),
            "keywords": [name],
            "checked": entry !== undefined,
            "keepOpen": true,
            "searchable": false,
            "action": () => {
                return entry ? TopBar.BarEditor.disable(name) : TopBar.BarEditor.enable(name);
            }
        };
    })

    // "workspaces" -> "Workspaces".
    function pretty(name) {
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

}
