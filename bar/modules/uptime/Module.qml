import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * uptime/Module.qml
 * ------------------------------------------------------------
 * uptime: time since boot, e.g. "2d 21h" or "3h 12m".
 * Reads /proc/uptime once a minute.
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "lime"
    property int seconds: 0

    icon: "\u{F0150}"
    textIcon: "up"
    label: {
        const days = Math.floor(root.seconds / 86400);
        const hours = Math.floor(root.seconds % 86400 / 3600);
        const mins = Math.floor(root.seconds % 3600 / 60);
        return days > 0 ? days + "d " + hours + "h" : hours + "h " + mins + "m";
    }

    FileView {
        id: file

        path: "/proc/uptime"
        onLoaded: root.seconds = Math.floor(parseFloat(file.text()))
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: file.reload()
    }
}
