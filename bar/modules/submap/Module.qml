import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../.."
import "../../components"
/**
 * submap/Module.qml
 * ------------------------------------------------------------
 * submap: the active Hyprland submap (e.g. "resize"), hidden otherwise.
 * Updates from Hyprland's events, no polling.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "accent"
    property string submap: ""

    visible: root.submap !== ""
    icon: "\u{F030C}"
    textIcon: "map"
    label: root.submap
    alwaysLabel: true
    iconColor: tintColor
    labelColor: BarColors.accent
    bold: true

    Connections {
        function onRawEvent(event) {
            if (event.name === "submap")
                root.submap = event.data;

        }

        target: Hyprland
    }
}
