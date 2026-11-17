/**
 * ScreensaverMenu.qml
 * ------------------------------------------------------------
 * Control Menu module inside Style: preview and pick the screensaver design
 * (Style › Screensaver), like Style › Greeter.
 *
 * RESPONSIBILITY:
 * - One submenu per design (features/screensaver/designs/Designs.js):
 *   Preview and Use this design; the design in use is marked with ✓.
 * - Creates the screensaver itself (features/screensaver/Screensaver.qml)
 *   with its IPC "screensaver".
 *
 * HOW TO MODIFY:
 * - ADD A DESIGN: see features/screensaver/designs/Designs.js.
 * - Change when it starts in Setup › Power › Screensaver after, and turn it
 *   on or off in Trigger › Toggle › Screensaver.
 *
 * NOTE:
 * - Saved as "screensaver": { "design": "<id>" } in state/appearance.json.
 * - Design rows have searchable: false like the other Style lists.
 * - A preview shows that design without changing the saved one; move the
 *   mouse or press a key to end it, and the menu opens again where you were.
 * - Routes: style.screensaver, style.screensaver.<design>.preview
 */

import "../../../../appearance" as Style
import "../../../screensaver" as Feature
import "../../../screensaver/designs/Designs.js" as Designs
import QtQuick
import Quickshell

Scope {
    id: root

    // Route to open again after a preview started from this menu ("" = none).
    property string reopenRoute: ""
    // The chosen design (first one when nothing is saved).
    readonly property var current: Designs.find(Style.Appearance.data?.screensaver?.design ?? "")
    // Glyph shown in the entry's icon box.
    property string icon: "\u{F0A73}"
    // Main text of the entry and the submenu title.
    property string label: "Screensaver"
    // Secondary text below the label.
    property string description: "Current: " + root.current.label
    // Extra words that make the entry show up in search.
    property var keywords: ["screensaver", "skärmsläckare", "idle", "clock", "starfield", "matrix", "mystify"]
    // One submenu per design: Preview and Use this design.
    property var rows: Designs.list.map((design) => {
        return {
            "icon": design.icon,
            "label": design.label,
            "description": design.description,
            "keywords": ["screensaver", design.id],
            "current": design.id === root.current.id,
            "searchable": false,
            "rows": [{
                "icon": "\u{F0208}",
                "label": "Preview",
                "description": "Show " + design.label + " now, without changing anything",
                "keywords": ["preview", "test", "show"],
                "action": () => {
                    root.reopenRoute = "style.screensaver." + root.routeName(design.label);
                    saver.preview(design.id);
                }
            }, {
                "icon": "\u{F012C}",
                "label": "Use this design",
                "description": design.id === root.current.id ? "In use" : "Shown when the computer is idle",
                "keywords": ["use", "apply", "choose"],
                "keepOpen": true,
                "action": () => {
                    return Style.Appearance.setValue("screensaver", "design", design.id);
                }
            }]
        };
    })

    // "Terminal rain" -> "terminal-rain", like ControlMenuService.routeName().
    function routeName(label) {
        return String(label).trim().toLowerCase().replace(/\s+/g, "-");
    }

    // The screensaver itself (IPC "screensaver").
    // After a preview from this menu, the menu opens again where you were.
    Feature.Screensaver {
        id: saver

        onStopped: (wasPreview) => {
            if (wasPreview && root.reopenRoute !== "")
                reopenTimer.restart();
            else
                root.reopenRoute = "";
        }
    }

    // Waits until the screensaver windows are gone (they hold the keyboard),
    // then opens the menu where the preview was started.
    Timer {
        id: reopenTimer

        interval: 300
        onTriggered: {
            Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", root.reopenRoute]);
            root.reopenRoute = "";
        }
    }

}
