/**
 * NetworkDevice.qml
 * ------------------------------------------------------------
 * Displays a Wi-Fi network with its connection state, signal strength and
 * available actions. Supports visible and saved network entries.
 *
 * HOW TO MODIFY:
 * - Change implicitHeight to adjust the card height.
 * - Modify the icons and labels to customize the appearance.
 * - Adjust button dimensions and layout spacing.
 * - Modify signalIcon() to customize signal indicators.
 * - To extend it:
 *     1. Add additional properties for network information.
 *     2. Display the information using shared Dashboard components.
 *     3. Expose new user interactions through signals.
 *
 * NOTE:
 * - This component does not manage network connections.
 * - NetworkService.qml handles all backend operations.
 * - Saved network actions should use profile UUIDs.
 * - The Cancel button only emits a cancellation request.
 */

import "../../../../../ui" as Common
import "../../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts

Common.Card {
    id: root

    // Provides the network entry displayed by this card.
    required property var entry
    // Indicates whether the entry is a saved connection profile.
    property bool saved: false
    // Indicates whether this network is currently connected.
    property bool connected: false
    // Indicates whether a connection attempt is in progress.
    property bool connecting: false
    // Disables other actions while a network operation is running.
    property bool busy: false

    // Requests a connection to the displayed network.
    signal connectClicked()
    // Requests disconnection from the active network.
    signal disconnectClicked()
    // Requests cancellation of an ongoing connection attempt.
    signal cancelClicked()
    // Requests removal of a saved network profile.
    signal forgetClicked()

    // Returns the appropriate Wi-Fi icon for the signal strength.
    function signalIcon(strength) {
        if (strength >= 75)
            return "󰤨";

        if (strength >= 50)
            return "󰤥";

        if (strength >= 25)
            return "󰤢";

        return "󰤟";
    }

    // Returns whether the displayed network requires authentication.
    function isSecured() {
        return entry.security !== undefined && entry.security !== "" && entry.security !== "--";
    }

    // Defines the network card dimensions and appearance.
    implicitWidth: 0
    implicitHeight: 68
    outlined: false
    clickable: false

    // Arranges the network icon, information and action buttons.
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 12
        spacing: 10

        // Displays an icon based on the Wi-Fi signal strength.
        Common.CustomText {
            text: root.saved ? "󰖩" : root.signalIcon(root.entry.signal || 0)
            color: root.connected ? Style.Theme.success : root.connecting ? Style.Theme.accent : Style.Theme.textPrimary
            font.pixelSize: 22
        }

        // Displays the network name and connection status.
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3

            // Displays the network name.
            Common.CustomText {
                Layout.fillWidth: true
                text: root.saved ? (root.entry.name || "Unknown network") : (root.entry.ssid || "Unknown network")
                font.pixelSize: 13
                font.bold: true
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }

            // Displays connection progress or the network security state.
            Common.CustomText {
                text: root.connecting ? "Connecting..." : root.connected ? "Connected" : root.saved ? "Saved network" : root.isSecured() ? "Secured" : "Open network"
                color: root.connected ? Style.Theme.success : root.connecting ? Style.Theme.accent : Style.Theme.textSecondary
                font.pixelSize: 11
            }

        }

        // Displays signal strength for visible Wi-Fi networks.
        Common.CustomText {
            visible: !root.saved
            text: (root.entry.signal || 0) + "%"
            variant: "secondary"
            font.pixelSize: 11
        }

        // Connects, disconnects or cancels the selected network operation.
        Common.CustomButton {
            Layout.preferredWidth: root.connecting ? 82 : root.connected ? 104 : 82
            Layout.preferredHeight: 32
            text: root.connecting ? "Cancel" : root.connected ? "Disconnect" : "Connect"
            outlined: true
            // Allows cancellation even while the service is busy.
            enabled: root.connecting || !root.busy
            onClicked: {
                if (root.connecting)
                    root.cancelClicked();
                else if (root.connected)
                    root.disconnectClicked();
                else
                    root.connectClicked();
            }
        }

        // Removes a saved Wi-Fi connection profile.
        Common.IconButton {
            visible: root.saved
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            icon: "󰆴"
            iconSize: 15
            enabled: !root.busy
            onClicked: root.forgetClicked()
        }

    }

}
