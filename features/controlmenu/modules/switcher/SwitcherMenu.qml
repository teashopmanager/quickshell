/**
 * SwitcherMenu.qml
 * ------------------------------------------------------------
 * Control Menu module inside Style: pick the Alt+Tab window switcher style
 * (Style › Switcher). The style in use is marked with ✓.
 *
 * HOW TO MODIFY:
 * - ADD A STYLE: see features/switcher/Styles.js.
 *
 * NOTE:
 * - Saved as style in state/switcher.json; the next Alt+Tab uses it.
 * - Style rows have searchable: false like the other Style lists.
 * - Route: style.switcher
 */

import "../../../../appearance" as Style
import "../../../switcher/Styles.js" as Styles
import QtQuick
import Quickshell

Scope {
    id: root

    readonly property var current: Styles.find(Style.Appearance.data?.switcher?.style ?? "")
    property string icon: "\u{F04E1}"
    property string label: "Switcher"
    property string description: "Current: " + root.current.label
    property var keywords: ["switcher", "alt tab", "alt+tab", "windows", "fönster", "växla"]
    property var rows: Styles.list.map((style) => {
        return {
            "icon": style.icon,
            "label": style.label,
            "description": style.description,
            "keywords": ["switcher", style.id],
            "current": style.id === root.current.id,
            "searchable": false,
            "keepOpen": true,
            "action": () => {
                return Style.Appearance.setValue("switcher", "style", style.id);
            }
        };
    })
}
