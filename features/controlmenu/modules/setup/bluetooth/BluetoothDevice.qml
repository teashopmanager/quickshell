/**
 * BluetoothDevice.qml
 * ------------------------------------------------------------
 * Displays a reusable Bluetooth device card. Shows device information,
 * connection state and actions.
 *
 * HOW TO MODIFY:
 * - Change cardHeight to adjust the device card height.
 * - Change actionButtonWidth to adjust the main button width.
 * - Change actionButtonHeight to adjust button height.
 * - Update deviceIcon to customize device type icons.
 * - Modify the layout spacing and margins.
 * - To extend it:
 *     1. Add additional device properties to bluetooth_backend.py.
 *     2. Expose the properties through BluetoothService.qml.
 *     3. Add new device states or actions in this component.
 *     4. Forward new actions through actionRequested().
 *
 * NOTE:
 * - This component only displays device information.
 * - It does not execute Bluetooth commands.
 * - All actions are forwarded to the parent component.
 * - Bluetooth devices are identified by their MAC address.
 */

import "../../../../../ui" as Common
import "../../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts

Common.Card {
    id: root

    // Provides Bluetooth device information from the service.
    required property var device
    // Identifies the device section: connected, saved or available.
    required property string section
    // Indicates whether a Bluetooth operation is running.
    property bool busy: false
    // Controls the height of the device card.
    property int cardHeight: 72
    // Controls the width of the main action button.
    property int actionButtonWidth: 94
    // Controls the height of device action buttons.
    property int actionButtonHeight: 32
    // Checks whether the device has a readable name.
    readonly property bool unknownDevice: {
        const name = (root.device.name || "").trim();
        return name === "" || name === "Unknown device" || /^([0-9A-F]{2}[:-]){5}[0-9A-F]{2}$/i.test(name);
    }
    // Selects the icon based on the Bluetooth device type.
    readonly property string deviceIcon: {
        const icon = root.device.icon || "";
        if (icon.includes("audio-headset"))
            return "󰋎";

        if (icon.includes("audio-headphones"))
            return "󰋋";

        if (icon.includes("audio"))
            return "󰓃";

        if (icon.includes("input-keyboard"))
            return "󰌌";

        if (icon.includes("input-mouse"))
            return "󰍽";

        if (icon.includes("phone"))
            return "󰏲";

        return "󰂯";
    }
    // Selects the main action for the current device section.
    readonly property string deviceAction: {
        switch (root.section) {
        case "connected":
            return "disconnect";
        case "saved":
            return "connect";
        default:
            return "pair";
        }
    }
    // Selects the button label for the current device section.
    readonly property string actionLabel: {
        switch (root.deviceAction) {
        case "disconnect":
            return "Disconnect";
        case "connect":
            return "Connect";
        default:
            return "Pair";
        }
    }
    // Selects the status label for the current device section.
    readonly property string statusLabel: {
        switch (root.section) {
        case "connected":
            return "Connected";
        case "saved":
            return "Paired";
        default:
            return "Available";
        }
    }

    // Requests a Bluetooth action for the selected device.
    signal actionRequested(string action, string address)

    // Configures the shared card appearance.
    implicitWidth: 0
    implicitHeight: root.cardHeight
    outlined: false
    clickable: false

    // Arranges the device icon, information and action buttons.
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        // Displays an icon representing the device type.
        Common.CustomText {
            Layout.preferredWidth: 28
            text: root.deviceIcon
            font.pixelSize: 23
            horizontalAlignment: Text.AlignHCenter
        }

        // Displays the device name, address and connection state.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 3

            // Displays the Bluetooth device name.
            Common.CustomText {
                Layout.fillWidth: true
                text: root.unknownDevice ? "Unknown device" : root.device.name
                font.pixelSize: 13
                font.bold: true
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }

            // Displays the MAC address when the device name is unknown.
            Common.CustomText {
                Layout.fillWidth: true
                visible: root.unknownDevice
                text: root.device.address || ""
                variant: "caption"
                font.pixelSize: 10
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }

            // Displays the current connection or pairing state.
            Common.CustomText {
                Layout.fillWidth: true
                text: root.statusLabel
                color: root.section === "connected" ? Style.Theme.success : Style.Theme.textSecondary
                font.pixelSize: 11
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }

        }

        // Executes the primary action for the current device.
        Common.CustomButton {
            Layout.preferredWidth: root.actionButtonWidth
            Layout.preferredHeight: root.actionButtonHeight
            text: root.actionLabel
            outlined: true
            enabled: !root.busy
            onClicked: {
                root.actionRequested(root.deviceAction, root.device.address);
            }
        }

        // Removes a saved Bluetooth device.
        Common.IconButton {
            visible: root.section === "saved"
            Layout.preferredWidth: visible ? 32 : 0
            Layout.preferredHeight: 32
            icon: "󰆴"
            iconSize: 15
            enabled: !root.busy
            onClicked: {
                root.actionRequested("forget", root.device.address);
            }
        }

    }

}
