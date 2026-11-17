/**
 * AudioDeviceItem.qml
 * ------------------------------------------------------------
 * Displays a single audio input or output device.
 *
 * Shows the device description and highlights the default device.
 * Allows users to select a different device.
 *
 * HOW TO MODIFY:
 * - Change the input and output icons in deviceIcon.
 * - Adjust card size, margins and spacing below.
 * - Modify the default-device indicator and colors.
 * - Change the card appearance in Card.qml.
 * - To extend it:
 *     1. Add new device information in audio_backend.py.
 *     2. Expose the information through the device property.
 *     3. Add UI elements to display the new fields.
 * - Rename the device tags (USB, CPU, GPU) in device_tag() in audio_backend.py.
 */

import "../../../../../appearance" as Style
import "../../../../../ui" as Common
import QtQuick
import QtQuick.Layouts

Common.Card {
    id: root

    // Contains device information returned by the audio backend.
    required property var device
    // Identifies the device category ("output" or "input").
    property string kind: "output"
    // Stores the internal device identifier used for selection.
    readonly property string deviceName: root.device && root.device.name ? String(root.device.name) : ""
    // Provides a readable device name, falling back to its identifier.
    readonly property string deviceDescription: root.device && root.device.description ? String(root.device.description) : root.deviceName
    // Shows where the device sits (USB, CPU, GPU, Bluetooth); "" when unknown.
    readonly property string deviceTag: root.device && root.device.tag ? String(root.device.tag) : ""
    // Indicates whether this is the default audio device.
    readonly property bool isDefault: root.device ? Boolean(root.device.default) : false
    // Selects the appropriate Nerd Font icon for the device category.
    readonly property string deviceIcon: root.kind === "input" ? "󰍬" : "󰕾"

    // Requests selection of a non-default audio device.
    signal deviceSelected(string name)

    implicitWidth: 260
    implicitHeight: 76
    selected: root.isDefault
    clickable: !root.isDefault && root.deviceName !== ""
    outlined: true
    // Notifies the parent when a different device is selected.
    onClicked: {
        if (!root.isDefault && root.deviceName !== "")
            root.deviceSelected(root.deviceName);

    }

    // Arranges the device icon, name and default indicator.
    RowLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        // Displays the device icon with default-device highlighting.
        Common.CustomText {
            text: root.deviceIcon
            font.pixelSize: 22
            color: root.isDefault ? Style.Theme.accent : Style.Theme.textSecondary
            Layout.alignment: Qt.AlignVCenter
        }

        // Contains the device description.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            // Displays the device name and highlights the default device.
            Common.CustomText {
                Layout.fillWidth: true
                text: root.deviceDescription
                font.bold: root.isDefault
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }

            // Displays the device tag under the name; hidden when the backend gives none.
            Common.CustomText {
                Layout.fillWidth: true
                visible: root.deviceTag !== ""
                text: root.deviceTag
                font.pixelSize: Style.Theme.fontSmall
                color: Style.Theme.textSecondary
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }

        }

        // Contains the default-device status indicator.
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            // Shows a checkmark when this is the default device.
            Common.CustomText {
                Layout.alignment: Qt.AlignHCenter
                text: root.isDefault ? "󰄬" : ""
                font.pixelSize: 16
                color: root.isDefault ? Style.Theme.accent : Style.Theme.textSecondary
            }

        }

    }

}
