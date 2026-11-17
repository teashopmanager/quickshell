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
 */
BarModule {
    id: root

    property string submap: ""

    visible: root.submap !== ""
    icon: "\u{F030C}"
    textIcon: "map"
    label: root.submap
    alwaysLabel: true
    iconColor: BarColors.accent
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
