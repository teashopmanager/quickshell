import QtQuick
import Quickshell
import Quickshell.Io
import "../../../appearance"
import "../.."
import "../../components"
/**
 * disk/Module.qml
 * ------------------------------------------------------------
 * disk: free space on a disk, e.g. "1.4T". Red when it is fullAt % full.
 * Change mount to watch another disk (e.g. "/home").
 * Checks every 5 minutes.
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "teal"
    readonly property string mount: "/"
    readonly property int fullAt: 90
    property string free: ""
    property int usedPercent: 0

    visible: root.free !== ""
    icon: "\u{F02CA}"
    textIcon: "dsk"
    label: root.free
    // 0-1 for the displays: how full the disk is.
    value: root.usedPercent / 100
    iconColor: root.usedPercent >= root.fullAt ? Theme.named("red") : tintColor

    // "Avail Use%" for the mount, e.g. "1.4T 21%".
    Process {
        id: dfProcess

        command: ["sh", "-c", "df -h --output=avail,pcent \"$1\" | tail -1", "sh", root.mount]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(/\s+/);
                root.free = parts[0] || "";
                root.usedPercent = parseInt(parts[1]) || 0;
            }
        }
    }

    Timer {
        interval: 5 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: dfProcess.running = true
    }

    // Mount, free space and how full it is.
    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Disk"
                value: root.mount
            }

            PopoutRow {
                name: "Free"
                value: root.free
            }

            PopoutRow {
                name: "Used"
                value: root.usedPercent + " %"
                valueColor: root.usedPercent >= root.fullAt ? BarColors.error : BarColors.foreground
            }

        }

    }

}
