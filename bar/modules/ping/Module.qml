import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * ping/Module.qml
 * ------------------------------------------------------------
 * ping: how long a packet takes to 1.1.1.1 and back, every 30 seconds.
 * Yellow above 80 ms, red above 200 ms or when it gets no answer.
 *   left click   ping again now
 *   hover        card with the last, the average and how many were lost
 * Has a value (fast = full), so Steps looks like a signal meter and Graph
 * shows the last 10.
 *
 * HOW TO MODIFY:
 *   The host: Control Menu › Style › Bar › Plugin settings › Ping
 *   ("pingHost" in state/bar.json); the interval below.
 *
 * Category: Network (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Edit mode › Settings opens these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.ping"
    // Own color in colored looks (edit mode can change it).
    tint: "sky"
    readonly property string host: BarStyle.pingHost
    readonly property int interval: 30000
    // ms of the last answer, -1 = no answer.
    property real last: -1
    // The last 10 answers in ms (-1 = lost).
    property var recent: []
    readonly property var answered: root.recent.filter((ms) => {
        return ms >= 0;
    })
    readonly property real average: root.answered.length > 0 ? root.answered.reduce((a, b) => {
        return a + b;
    }, 0) / root.answered.length : -1

    icon: "\u{F0002}"
    textIcon: "png"
    label: root.last >= 0 ? Math.round(root.last) + " ms" : "—"
    value: root.last >= 0 ? 1 - Math.min(root.last, 300) / 300 : 0
    iconColor: root.last < 0 || root.last > 200 ? BarColors.error : root.last > 80 ? BarColors.warning : tintColor
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && !pinger.running)
            pinger.running = true;

    }

    Process {
        id: pinger

        command: ["ping", "-c", "1", "-W", "2", root.host]

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/time=([\d.]+)/);
                root.last = match ? parseFloat(match[1]) : -1;
                root.recent = root.recent.concat([root.last]).slice(-10);
            }
        }

    }

    Timer {
        interval: root.interval
        running: root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!pinger.running)
                pinger.running = true;

        }
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Host"
                value: root.host
            }

            PopoutRow {
                name: "Last"
                value: root.last >= 0 ? root.last.toFixed(1) + " ms" : "no answer"
            }

            PopoutRow {
                name: "Average"
                value: root.average >= 0 ? root.average.toFixed(1) + " ms" : "—"
            }

            PopoutRow {
                name: "Lost"
                value: (root.recent.length - root.answered.length) + " of " + root.recent.length
            }

        }

    }

}
