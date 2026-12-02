import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * power/Module.qml
 * ------------------------------------------------------------
 * power: how many watts the computer uses right now (or charges with).
 *
 * Read from the battery in /sys every 2 seconds. Hidden without a battery.
 *   hover  card with status, watts and what is "a lot" (maxWatts)
 * Has a value, so every display works (Graph shows the last 20 s).
 *
 * HOW TO MODIFY:
 *   The watts that fill a bar or ring (and turn the icon yellow): Control
 *   Menu › Style › Bar › Plugin settings › Power ("powerMax" in state/bar.json).
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Edit mode › Settings opens these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.power"
    // Own color in colored looks (edit mode can change it).
    tint: "lime"
    readonly property real maxWatts: BarStyle.powerMax
    // The battery folder, e.g. /sys/class/power_supply/BAT0 ("" = none).
    property string battery: ""
    // power_now (µW), or current_now (µA) times voltage_now (µV).
    property bool hasPower: false
    property real microA: 0
    property real microV: 0
    property real microW: 0
    property string status: ""
    readonly property real watts: root.hasPower ? root.microW / 1e6 : root.microA * root.microV / 1e12
    readonly property bool charging: root.status === "Charging"

    visible: root.battery !== ""
    icon: "\u{F140C}"
    textIcon: "pwr"
    label: (root.charging ? "+" : "") + root.watts.toFixed(1) + " W"
    value: Math.min(1, root.watts / root.maxWatts)
    iconColor: !root.charging && root.watts >= root.maxWatts ? BarColors.warning : tintColor

    // Finds the battery and which files it has.
    Process {
        running: true
        command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do [ -r $b/status ] || continue; echo $b; [ -r $b/power_now ] && echo power || echo current; exit; done"]

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                root.battery = lines[0] ?? "";
                root.hasPower = lines[1] === "power";
            }
        }

    }

    FileView {
        id: powerView

        path: root.battery !== "" && root.hasPower ? root.battery + "/power_now" : ""
        printErrors: false
        onLoaded: root.microW = Math.abs(parseFloat(powerView.text()) || 0)
    }

    FileView {
        id: currentView

        path: root.battery !== "" && !root.hasPower ? root.battery + "/current_now" : ""
        printErrors: false
        onLoaded: root.microA = Math.abs(parseFloat(currentView.text()) || 0)
    }

    FileView {
        id: voltageView

        path: root.battery !== "" && !root.hasPower ? root.battery + "/voltage_now" : ""
        printErrors: false
        onLoaded: root.microV = parseFloat(voltageView.text()) || 0
    }

    FileView {
        id: statusView

        path: root.battery !== "" ? root.battery + "/status" : ""
        printErrors: false
        onLoaded: root.status = statusView.text().trim()
    }

    Timer {
        interval: 2000
        running: root.battery !== "" && root.visible
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            statusView.reload();
            if (root.hasPower) {
                powerView.reload();
            } else {
                currentView.reload();
                voltageView.reload();
            }
        }
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Battery"
                value: root.status
            }

            PopoutRow {
                name: root.charging ? "Charging with" : "Using"
                value: root.watts.toFixed(1) + " W"
            }

            PopoutRow {
                name: "A lot is"
                value: root.maxWatts + " W"
                valueColor: BarColors.muted
            }

        }

    }

}
