import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * failed/Module.qml
 * ------------------------------------------------------------
 * failed: shows when a systemd service has failed (system or user), with
 * how many. Hidden when all is well. Checks every minute.
 *   left click   a terminal with the failed services and recent errors
 *   right click  check again now
 *   hover        card with the failed services
 * Pulses while something has failed.
 *
 * HOW TO MODIFY:
 *   terminal: the terminal left click opens. Clear a failed service with
 *   "systemctl reset-failed <name>" (add --user for user services).
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "red"
    readonly property string terminal: "kitty"
    // Failed units: [{scope: "system" / "user", unit}].
    property var units: []

    visible: root.units.length > 0
    icon: "\u{F002A}"
    textIcon: "err"
    label: String(root.units.length)
    pulse: root.units.length > 0
    pulseLabel: "Pulse while failed"
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton)
            reader.running = true;
        else if (mouse.button === Qt.LeftButton)
            Quickshell.execDetached([root.terminal, "--title", "Failed services", "-e", "bash", "-c", "systemctl --failed --no-pager; systemctl --user --failed --no-pager; echo; journalctl -b -p err -n 30 --no-pager; read -rsn1 -p '  Press any key to close' _"]);
    }

    Process {
        id: reader

        command: ["sh", "-c", "systemctl --failed --plain --no-legend --no-pager 2>/dev/null | awk '{print \"system \" $1}'; " + "systemctl --user --failed --plain --no-legend --no-pager 2>/dev/null | awk '{print \"user \" $1}'"]

        stdout: StdioCollector {
            onStreamFinished: {
                root.units = text.trim().split("\n").filter((line) => {
                    return line.includes(" ");
                }).map((line) => {
                    const parts = line.split(" ");
                    return {
                        "scope": parts[0],
                        "unit": parts[1]
                    };
                });
            }
        }

    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!reader.running)
                reader.running = true;

        }
    }

    popout: Component {
        Column {
            spacing: 2

            Repeater {
                model: root.units.slice(0, 8)

                delegate: PopoutRow {
                    required property var modelData

                    name: modelData.unit
                    value: modelData.scope
                    valueColor: BarColors.muted
                }

            }

            PopoutRow {
                name: "Click"
                value: "details in " + root.terminal
                valueColor: BarColors.muted
            }

        }

    }

}
