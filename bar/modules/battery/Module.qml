import QtQuick
import Quickshell.Services.UPower
import "../.."
import "../../components"
/**
 * battery/Module.qml
 * ------------------------------------------------------------
 * Battery level through UPower. Hidden on computers without a battery.
 * Green above 50%, yellow above 20%, red below.
 */
BarModule {
    // Own color in colored looks (edit mode can change it).
    tint: "green"
    readonly property UPowerDevice device: UPower.displayDevice
    readonly property int percent: Math.round((device?.percentage ?? 0) * 100)
    readonly property bool charging: device?.state === UPowerDeviceState.Charging
    readonly property var icons: ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]

    visible: device?.isLaptopBattery ?? false
    icon: charging ? "󰂄" : icons[Math.min(9, Math.floor(percent / 10))]
    iconColor: charging || percent > 50 ? BarColors.success
        : percent > 20 ? BarColors.warning
        : BarColors.error
    label: percent + "%"
}
