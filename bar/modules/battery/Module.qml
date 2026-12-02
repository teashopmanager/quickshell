import QtQuick
import Quickshell.Services.UPower
import "../.."
import "../../components"
/**
 * battery/Module.qml
 * ------------------------------------------------------------
 * Battery level through UPower. Hidden on computers without a battery.
 * Its own color above 50%, yellow above 20%, red below.
 *   hover  card with status, time left, power draw and health
 *   below lowAt % (not charging) the icon pulses
 *
 * HOW TO MODIFY:
 * - lowAt: where the pulsing starts.
 * - Add a line to the card: copy a PopoutRow in "popout".
 *
 * Category: System (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "green"
    readonly property int lowAt: 15
    readonly property UPowerDevice device: UPower.displayDevice
    readonly property int percent: Math.round((device?.percentage ?? 0) * 100)
    readonly property bool charging: device?.state === UPowerDeviceState.Charging
    readonly property var icons: ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]

    // 8100 -> "2 h 15 min", 0 -> "".
    function duration(seconds) {
        if (!seconds || seconds <= 0)
            return "";

        const h = Math.floor(seconds / 3600);
        const m = Math.round(seconds % 3600 / 60);
        return h > 0 ? h + " h " + m + " min" : m + " min";
    }

    visible: device?.isLaptopBattery ?? false
    icon: charging ? "󰂄" : icons[Math.min(9, Math.floor(percent / 10))]
    iconColor: charging || percent > 50 ? tintColor : percent > 20 ? BarColors.warning : BarColors.error
    label: percent + "%"
    // 0-1 for the displays (bar, ring, ...).
    value: percent / 100
    pulse: !charging && percent <= lowAt
    pulseLabel: "Pulse when low"

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Battery"
                value: root.percent + " %"
            }

            PopoutRow {
                name: "Status"
                value: root.charging ? "Charging" : root.device?.state === UPowerDeviceState.FullyCharged ? "Full" : root.device?.state === UPowerDeviceState.PendingCharge ? "Not charging" : "On battery"
            }

            PopoutRow {
                visible: value !== ""
                name: root.charging ? "Full in" : "Time left"
                value: root.duration(root.charging ? root.device?.timeToFull : root.device?.timeToEmpty)
            }

            PopoutRow {
                visible: (root.device?.changeRate ?? 0) > 0
                name: root.charging ? "Charging at" : "Using"
                value: (root.device?.changeRate ?? 0).toFixed(1) + " W"
            }

            PopoutRow {
                visible: root.device?.healthSupported ?? false
                name: "Health"
                value: Math.round(root.device?.healthPercentage ?? 0) + " %"
            }

        }

    }
}
