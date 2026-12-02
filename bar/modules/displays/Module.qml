import QtQuick
import Quickshell
import "../.."
import "../../components"
/**
 * displays/Module.qml
 * ------------------------------------------------------------
 * displays: how many screens are connected.
 *   left click   Control Menu › Setup › Display
 *   hover        card with each screen's size and scale
 * Variants (edit mode): Count, External (hidden with only the built-in screen).
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "accent"
    readonly property var screens: Array.from(Quickshell.screens)

    variants: ["count", "external"]
    visible: root.variant === "count" || root.screens.length > 1
    icon: root.screens.length > 1 ? "\u{F037A}" : "\u{F0379}"
    textIcon: "scr"
    label: String(root.screens.length)
    clickable: true
    menuRoute: "setup.display"

    popout: Component {
        Column {
            spacing: 2

            Repeater {
                model: root.screens

                delegate: PopoutRow {
                    required property var modelData
                    readonly property real scale: modelData.devicePixelRatio || 1

                    minWidth: 240
                    name: modelData.name + (modelData.model ? "  ·  " + modelData.model : "")
                    value: Math.round(modelData.width * scale) + "×" + Math.round(modelData.height * scale) + "  ×" + Math.round(scale * 100) / 100
                }

            }

        }

    }

}
