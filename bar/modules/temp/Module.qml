import QtQuick
import Quickshell
import Quickshell.Io
import "../../../appearance"
import "../.."
import "../../components"
/**
 * temp/Module.qml
 * ------------------------------------------------------------
 * temp: CPU temperature, e.g. "52°". Yellow from warmAt, red from hotAt.
 * Finds the CPU sensor (coretemp, k10temp, zenpower, cpu_thermal) in
 * /sys/class/hwmon at start, then reads it every 3 seconds.
 * Hidden if no CPU sensor is found.
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "orange"
    readonly property int warmAt: 70
    readonly property int hotAt: 85
    property string sensor: ""
    property int celsius: 0

    visible: root.sensor !== ""
    icon: "\u{F050F}"
    textIcon: "tmp"
    label: root.celsius + "°"
    // 0-1 for the displays: 0-100 °C.
    value: Math.max(0, Math.min(1, root.celsius / 100))
    iconColor: root.celsius >= root.hotAt ? Theme.named("red") : root.celsius >= root.warmAt ? Theme.named("yellow") : tintColor
    labelColor: root.celsius >= root.hotAt ? Theme.named("red") : BarColors.foreground

    // Prints the first CPU sensor's temp1_input path.
    Process {
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name 2>/dev/null) in coretemp|k10temp|zenpower|cpu_thermal) [ -f $h/temp1_input ] && echo $h/temp1_input && exit;; esac; done"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: root.sensor = text.trim()
        }
    }

    // Millidegrees, e.g. 52000.
    FileView {
        id: file

        path: root.sensor
        printErrors: false
        onLoaded: root.celsius = Math.round(parseInt(file.text()) / 1000)
    }

    Timer {
        interval: 3000
        running: root.sensor !== ""
        repeat: true
        triggeredOnStart: true
        onTriggered: file.reload()
    }

    // Temperature and where it turns yellow / red.
    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "CPU"
                value: root.celsius + " °C"
                valueColor: root.celsius >= root.hotAt ? BarColors.error : root.celsius >= root.warmAt ? BarColors.warning : BarColors.foreground
            }

            PopoutRow {
                name: "Warm / hot at"
                value: root.warmAt + " / " + root.hotAt + " °C"
            }

        }

    }

}
