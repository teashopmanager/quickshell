/**
 * BarBehavior.qml
 * ------------------------------------------------------------
 * Submenu Style › Bar › Behavior: animations, hover cards, hover
 * sliders and how fast a card opens, for the whole bar.
 *
 * HOW TO MODIFY:
 * - ADD A SWITCH: add a row with "checked" and an action that calls
 *   TopBar.BarEditor.toggleSetting("<key>"), and handle the key in
 *   bar/BarStyle.qml (BEHAVIOR) and BarEditor.toggleSetting().
 * - Card delays: BarStyle.popoutDelays ([ms, label]).
 *
 * NOTE:
 * - Saved as "bar": { "animations", "popouts", "expands", "hoverHighlight",
 *   "popoutDelay" }
 *   in state/appearance.json, so Saved bars keep them.
 * - Single modules can turn their card, slide-out or pulse off in edit
 *   mode's inspector; "off" here wins over them.
 * - keepOpen: the bar changes while the menu stays open.
 * - Route: style.bar.behavior
 *   Also: qs ipc call baredit toggleSetting animations | popouts | expands | hoverHighlight
 */

import "../../../../bar" as TopBar
import QtQuick
import Quickshell

Scope {
    id: root

    property string icon: "\u{F0A90}"
    property string label: "Behavior"
    property string description: [TopBar.BarStyle.animate ? "animations" : "no animations", TopBar.BarStyle.popouts ? "cards" : "no cards", TopBar.BarStyle.expands ? "sliders" : "no sliders"].join("  ·  ")
    property var keywords: ["bar", "animation", "animations", "popup", "popout", "hover", "card", "slider", "animering", "beteende"]
    property var rows: [{
        "icon": "\u{F0A90}",
        "label": "Animations",
        "description": "Glide, fade and pulse (off: everything is instant)",
        "keywords": ["animation", "animations", "motion", "animering"],
        "checked": TopBar.BarStyle.animate,
        "keepOpen": true,
        "action": () => {
            return TopBar.BarEditor.toggleSetting("animations");
        }
    }, {
        "icon": "\u{F0BD7}",
        "label": "Hover cards",
        "description": "Calendar, battery, network, media ... when you hover a module",
        "keywords": ["popup", "popout", "card", "hover", "tooltip", "kort"],
        "checked": TopBar.BarStyle.popouts,
        "keepOpen": true,
        "action": () => {
            return TopBar.BarEditor.toggleSetting("popouts");
        }
    }, {
        "icon": "\u{F1542}",
        "label": "Hover sliders",
        "description": "Volume and brightness sliders, media buttons, the date",
        "keywords": ["slider", "expand", "hover", "reglage"],
        "checked": TopBar.BarStyle.expands,
        "keepOpen": true,
        "action": () => {
            return TopBar.BarEditor.toggleSetting("expands");
        }
    }, {
        "icon": "\u{F0CFE}",
        "label": "Hover highlight",
        "description": "Background under the mouse on clickable modules",
        "keywords": ["hover", "highlight", "markering"],
        "checked": TopBar.BarStyle.hoverHighlight,
        "keepOpen": true,
        "action": () => {
            return TopBar.BarEditor.toggleSetting("hoverHighlight");
        }
    }, {
        "icon": "\u{F0152}",
        "label": "Card delay",
        "description": "Current: " + root.delayLabel(TopBar.BarStyle.popoutDelay),
        "keywords": ["delay", "popup", "card", "fördröjning"],
        "rows": TopBar.BarStyle.popoutDelays.map((entry) => {
            return {
                "icon": "\u{F0152}",
                "label": entry[1],
                "description": entry[0] + " ms over a module",
                "keywords": ["delay", entry[1].toLowerCase()],
                "current": entry[0] === TopBar.BarStyle.popoutDelay,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return TopBar.BarEditor.setPopoutDelay(entry[0]);
                }
            };
        })
    }]

    // 350 -> "Normal", another value -> "500 ms".
    function delayLabel(ms) {
        const entry = TopBar.BarStyle.popoutDelays.find((e) => {
            return e[0] === ms;
        });
        return entry ? entry[1] : ms + " ms";
    }

}
