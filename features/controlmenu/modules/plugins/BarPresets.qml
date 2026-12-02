/**
 * BarPresets.qml
 * ------------------------------------------------------------
 * Submenu Style › Bar › Saved bars: save the bar you have now, and use or
 * delete the bars you saved.
 *
 * HOW TO MODIFY:
 * - They live in state/bar-presets.json as { "<name>": { the whole
 *   "bar" block } }, so you can also edit or rename them there.
 * - A saved bar is BarEditor.snapshot(): complete, so using it gives the
 *   same bar even after the style file changed. Bars saved before that
 *   only hold your own settings; save them again to make them complete.
 *
 * NOTE:
 * - Use this bar keeps the menu open, so you see the bar change at once.
 * - Delete asks first ("Are you sure you want to delete the bar
 *   "<name>"?", ui/ConfirmPopup.qml: Enter / Y yes, Esc / N no).
 * - Delete opens this menu again (openAt style.bar.saved-bars), since
 *   the bar's own submenu is gone.
 * - searchable: false: saved bars only show when searching inside
 *   Saved bars, not from the root.
 */

import "../../../../appearance" as Style
import "../../../../ui" as Common
import "../../../../bar" as TopBar
import QtQuick
import Quickshell

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F0C4F}"
    // Main text of the entry and the submenu title.
    property string label: "Saved bars"
    // Every saved bar: name -> bar settings.
    readonly property var presets: Style.Appearance.data?.barPresets ?? ({
    })
    readonly property var names: Object.keys(root.presets).sort((a, b) => {
        return a.localeCompare(b);
    })
    // Secondary text below the label.
    property string description: root.names.length === 0 ? "Save the bar you have now" : root.names.length + " saved  ·  save, use or delete"
    // Extra words that make the entry show up in search.
    property var keywords: ["bar", "preset", "presets", "saved", "save", "profile", "spara", "sparade"]
    // Save first, then one submenu per saved bar.
    property var rows: [{
        "icon": "\u{F0193}",
        "label": "Save current bar",
        "description": "Give the bar you have now a name and keep it",
        "keywords": ["save", "spara", "new"],
        "action": () => {
            return root.saveRequested();
        }
    }].concat(root.names.map((name) => {
        const bar = root.presets[name];
        return {
            "icon": root.icon,
            "label": name,
            "description": root.summary(bar),
            "keywords": [name],
            "current": TopBar.BarEditor.isCurrent(bar),
            "searchable": false,
            "rows": [{
                "icon": "\u{F012C}",
                "label": "Use this bar",
                "description": root.summary(bar),
                "keywords": ["use", "apply", "load", "byt"],
                "keepOpen": true,
                "action": () => {
                    return root.apply(name);
                }
            }, {
                "icon": "\u{F0A7A}",
                "label": "Delete",
                "description": "Forget \"" + name + "\" (the bar you have now stays); asks first",
                "keywords": ["delete", "remove", "ta bort"],
                "action": () => {
                    return root.askRemove(name);
                }
            }]
        };
    }))

    // Emitted by Save current bar; Plugins.qml opens the name window.
    signal saveRequested()

    // "islands · top · compact · chip · 17 modules"
    function summary(bar) {
        const parts = [bar.style || "default", bar.position || "top"];
        if (bar.compact === true)
            parts.push("compact");

        if (bar.look)
            parts.push(bar.look);

        const layout = bar.layout || {
        };
        let count = 0;
        ["left", "center", "right"].forEach((side) => {
            (layout[side] || []).forEach((group) => {
                count += group.length;
            });
        });
        if (count > 0)
            parts.push(count + " modules");

        return parts.join("  ·  ");
    }

    // Makes the saved bar the bar you have now.
    function apply(name) {
        const bar = root.presets[name];
        if (bar)
            Style.Appearance.setValue("", "bar", JSON.parse(JSON.stringify(bar)));

    }

    // Asks "Are you sure ...?" first; yes deletes, no goes back to the list.
    function askRemove(name) {
        confirm.ask("Delete saved bar", "Are you sure you want to delete the bar \"" + name + "\"? The bar you have now stays as it is.", "Delete", () => {
            return root.remove(name);
        });
    }

    // Forgets a saved bar, then shows the list of saved bars again.
    function remove(name) {
        const copy = JSON.parse(JSON.stringify(root.presets));
        delete copy[name];
        Style.Appearance.setValue("", "barPresets", copy);
        Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", "style.bar.saved-bars"]);
    }

    // "Are you sure?" before Delete. No (or Esc) shows the list again.
    Common.ConfirmPopup {
        id: confirm

        onAnswered: (yes) => {
            if (!yes)
                Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", "style.bar.saved-bars"]);

        }
    }

}
