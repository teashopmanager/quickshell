/**
 * bluetooth/Module.qml
 * ------------------------------------------------------------
 * Bluetooth on/off and the connected device's name.
 *   left click   Bluetooth on / off
 *   right click  Control Menu › Setup › Bluetooth
 */

import "../.."
import "../../components"
import QtQuick
import Quickshell.Bluetooth

// HOW TO MODIFY:
// - Change where right click leads: edit menuRoute (labels in lowercase,
//   spaces as "-", levels joined by dots).
// - Swap the buttons: change menuButton and the button check in onClicked.
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "blue"
    readonly property BluetoothAdapter adapter: Bluetooth.defaultAdapter
    readonly property var connectedDevices: adapter ? Array.from(adapter.devices.values).filter((device) => {
        return device.connected;
    }) : []
    readonly property bool isConnected: connectedDevices.length > 0

    // Control Menu route opened on right click.
    menuRoute: "setup.bluetooth"
    menuButton: Qt.RightButton
    // Short word instead of the icon in text styles (Terminal).
    textIcon: "bt"
    icon: adapter && adapter.enabled ? "󰂯" : "󰂲"
    iconColor: !adapter || !adapter.enabled ? BarColors.error : isConnected ? tintColor : BarColors.muted
    label: !adapter ? "no bt" : !adapter.enabled ? "" : isConnected ? connectedDevices[0].name : ""
    clickable: true
    // Left click: turn the adapter on or off (right click opens menuRoute).
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && root.adapter)
            root.adapter.enabled = !root.adapter.enabled;

    }
}
