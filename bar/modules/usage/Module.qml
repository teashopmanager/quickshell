import "../.."
import "../../components"
import QtQuick
import Quickshell.Io

/**
 * usage/Module.qml
 * ------------------------------------------------------------
 * CPU usage (󰻠 12%). Click to switch to memory (󰍛 4.1G).
 * Yellow above 70%, red above 90%. Reads /proc, no extra packages.
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "purple"
    property int interval: 2000 // ms between updates
    property bool showMemory: false
    property int cpuPercent: 0
    property int memPercent: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    // CPU counters from the last check.
    property real lastIdle: 0
    property real lastTotal: 0
    readonly property int percent: showMemory ? memPercent : cpuPercent

    // First line of /proc/stat: "cpu  user nice system idle iowait ..."
    function readCpu(text) {
        const values = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
        const idle = values[3] + (values[4] || 0);
        const total = values.reduce((sum, value) => {
            return sum + value;
        }, 0);
        const deltaTotal = total - lastTotal;
        if (lastTotal > 0 && deltaTotal > 0)
            cpuPercent = Math.round(100 * (1 - (idle - lastIdle) / deltaTotal));

        lastIdle = idle;
        lastTotal = total;
    }

    // /proc/meminfo: "MemTotal: 16000000 kB", "MemAvailable: 9000000 kB"
    function readMemory(text) {
        const total = Number((text.match(/MemTotal:\s+(\d+)/) || [])[1] || 0);
        const available = Number((text.match(/MemAvailable:\s+(\d+)/) || [])[1] || 0);
        if (total <= 0)
            return ;

        memUsedGb = (total - available) / 1024 / 1024;
        memTotalGb = total / 1024 / 1024;
        memPercent = Math.round(100 * (total - available) / total);
    }

    // Short word instead of the icon in text styles (Terminal).
    textIcon: "cpu"
    clickable: true
    icon: showMemory ? "󰍛" : "󰻠"
    label: showMemory ? memUsedGb.toFixed(1) + "G" : cpuPercent + "%"
    // 0-1 for the displays (bar, ring, graph, ...): CPU or memory.
    value: percent / 100
    iconColor: percent >= 90 ? BarColors.error : percent >= 70 ? BarColors.warning : tintColor
    onClicked: showMemory = !showMemory

    // CPU and memory on hover.
    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "CPU"
                value: root.cpuPercent + " %"
                valueColor: root.cpuPercent >= 90 ? BarColors.error : root.cpuPercent >= 70 ? BarColors.warning : BarColors.foreground
            }

            PopoutRow {
                name: "Memory"
                value: root.memUsedGb.toFixed(1) + " / " + root.memTotalGb.toFixed(1) + " GB (" + root.memPercent + " %)"
            }

            PopoutRow {
                name: "Click"
                value: root.showMemory ? "show CPU" : "show memory"
                valueColor: BarColors.muted
            }

        }

    }

    Timer {
        interval: root.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            cpuFile.reload();
            memFile.reload();
        }
    }

    FileView {
        id: cpuFile

        path: "/proc/stat"
        onLoaded: root.readCpu(text())
    }

    FileView {
        id: memFile

        path: "/proc/meminfo"
        onLoaded: root.readMemory(text())
    }

}
