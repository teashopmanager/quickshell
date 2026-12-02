import QtQuick
import Quickshell
import Quickshell.Io
import "../../../appearance"
import "../.."
import "../../components"
/**
 * nightlight/Module.qml
 * ------------------------------------------------------------
 * nightlight: warm screen colors (hyprsunset), like Control Menu › Toggle.
 *   click  on / off
 * Uses the same script as the Toggle menu, so both always agree.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "yellow"
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/features/controlmenu/modules/toggle/toggles.sh"
    property bool on: false

    icon: "\u{F0594}"
    textIcon: "nit"
    label: root.on ? "On" : ""
    iconColor: root.on ? Theme.named("yellow") : BarColors.muted
    clickable: true
    onClicked: toggleProcess.running = true

    // Reads the state: {"nightlight": true, ...}
    Process {
        id: statusProcess

        command: [root.script, "status"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.on = JSON.parse(text).nightlight === true;
                } catch (error) {
                }
            }
        }
    }

    // Switches it, then reads the state again.
    Process {
        id: toggleProcess

        command: [root.script, "toggle", "nightlight"]
        onExited: statusProcess.running = true
    }

    // Catches changes made from the Control Menu.
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: statusProcess.running = true
    }
}
