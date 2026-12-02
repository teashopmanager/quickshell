import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * netspeed/Module.qml
 * ------------------------------------------------------------
 * netspeed: download and upload speed, e.g. "↓2.1M ↑120K" (per second).
 * Adds up every network interface except loopback.
 * Reads /proc/net/dev every 2 seconds.
 *
 * Category: Network (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "teal"
    readonly property int interval: 2000
    property real lastRx: -1
    property real lastTx: -1
    property real down: 0
    property real up: 0

    // Bytes per second -> "120K", "2.1M".
    function speed(bytes) {
        if (bytes >= 1048576)
            return (bytes / 1048576).toFixed(1) + "M";

        return Math.round(bytes / 1024) + "K";
    }

    icon: "\u{F04E2}"
    textIcon: "net"
    label: "↓" + root.speed(root.down) + " ↑" + root.speed(root.up)
    alwaysLabel: true

    FileView {
        id: file

        path: "/proc/net/dev"
        onLoaded: {
            let rx = 0;
            let tx = 0;
            for (const line of file.text().split("\n").slice(2)) {
                const [name, data] = line.split(":");
                if (!data || name.trim() === "lo")
                    continue;

                const fields = data.trim().split(/\s+/);
                rx += Number(fields[0]);
                tx += Number(fields[8]);
            }
            if (root.lastRx >= 0) {
                root.down = Math.max(0, rx - root.lastRx) * 1000 / root.interval;
                root.up = Math.max(0, tx - root.lastTx) * 1000 / root.interval;
            }
            root.lastRx = rx;
            root.lastTx = tx;
        }
    }

    Timer {
        interval: root.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: file.reload()
    }
}
