/**
 * WifiWindow.qml
 * ------------------------------------------------------------
 * Keyboard-driven Wi-Fi window, opened from Control Menu › Setup.
 *
 * RESPONSIBILITY:
 * - Looks like the Dashboard Network module: header with Wi-Fi
 *   switch, tabs, status line, network cards and connection details.
 * - Networks: the connected network and nearby networks.
 * - Saved: saved Wi-Fi profiles with auto-connect.
 * - Asks for a password before joining a new secured network.
 * - Works fully with the keyboard; the mouse still works too.
 *
 * USES:
 * - services/network/NetworkService.qml     state and nmcli backend
 * - network/NetworkDevice.qml                network cards
 * - network/ConnectionDetails.qml            details of the connection
 * - network/NetworkPasswordDialog.qml        password prompt
 *
 * KEYS:
 * - Up / Down, Ctrl+P / Ctrl+N    Select a network
 * - Enter                         Connect / Disconnect / Cancel
 * - S                             Scan for networks
 * - P                             Wi-Fi on / off
 * - I                             Show / hide connection details
 * - A                             Toggle auto-connect (Saved)
 * - Delete                        Forget the profile (Saved)
 * - Tab                           Switch between Networks and Saved
 * - Backspace                     Back to the Control Menu
 * - Esc                           Close
 * - In the password prompt: Enter connects, Tab shows the
 *   password, Esc cancels.
 *
 * HOW TO MODIFY:
 * - Change the size with "popups": { "wifi": { "width": 560, "height": 640 } }
 *   in state/appearance.json ("setup" sets Audio, Wi-Fi and Bluetooth at once).
 * - Change the cards in network/.
 * - Change the backend in services/network/scripts/network_backend.py.
 *
 * NOTE:
 * - NetworkService polls only while the window is visible.
 * - A connection keeps going if the window is closed.
 * - The selected card has the hover background.
 */

import "../../../../ui" as Common
import "../../../../services/network" as Network
import "../../../../appearance" as Style
import "./network" as NetworkComponents
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    // Window size, excluding the shadow: "wifi" (or "setup") in "popups"
    // in state/appearance.json, see appearance/WindowSizes.qml.
    property int windowWidth: Style.WindowSizes.wifiWidth
    property int windowHeight: Style.WindowSizes.wifiHeight
    // Selected tab: 0 = Networks, 1 = Saved.
    property int currentTab: 0
    // Selected row on the current tab.
    property int selectedIndex: 0
    // Indicates whether the window is open.
    readonly property bool isOpen: popup.isOpen
    // SSID waiting for a password, and whether the prompt is shown.
    property string pendingSsid: ""
    property bool passwordDialogOpen: false
    // The connected Wi-Fi network, or null.
    readonly property var connectedNetwork: (networkService.connectionType === "wifi" && networkService.networks.find((entry) => {
        return entry.connected;
    })) || null
    // Nearby networks that are not connected.
    readonly property var availableNetworks: networkService.networks.filter((entry) => {
        return !entry.connected;
    })
    // Saved Wi-Fi profiles.
    readonly property var savedProfiles: networkService.savedProfiles || []
    // Selectable rows on the current tab, in display order.
    readonly property var currentRows: root.currentTab === 0 ? (root.connectedNetwork ? [root.connectedNetwork] : []).concat(root.availableNetworks) : root.savedProfiles
    // The selected row, or null.
    readonly property var selectedRow: root.currentRows[root.selectedIndex] || null
    // Label for what Enter does on the selected row.
    readonly property string selectedActionLabel: {
        const row = root.selectedRow;
        if (!row)
            return "Select";

        if (root.currentTab === 1)
            return root.isProfileConnected(row) ? "Connected" : "Connect";

        if (row.connected)
            return "Disconnect";

        if (root.isConnecting(row))
            return "Cancel";

        return "Connect";
    }
    // Tabs shown below the header.
    readonly property var tabs: ["Networks", "Saved"]

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()

    // Opens the window on the Networks tab.
    function open() {
        root.currentTab = 0;
        root.selectedIndex = 0;
        root.cancelPassword();
        popup.open();
        keyHandler.forceActiveFocus();
    }

    // Closes the window.
    function close() {
        root.cancelPassword();
        popup.close();
    }

    // Closes the window and asks to return to the Control Menu.
    function goBack() {
        root.close();
        root.backRequested();
    }

    // Shows a tab and selects its first row.
    function showTab(tab) {
        root.currentTab = tab;
        root.selectedIndex = 0;
        Qt.callLater(root.scrollToSelected);
    }

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        const count = root.currentRows.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, count - 1));
        Qt.callLater(root.scrollToSelected);
    }

    // Returns whether a network is the one being connected.
    function isConnecting(entry) {
        return !!entry && networkService.connecting && networkService.connectingSsid === entry.ssid;
    }

    // Returns whether a saved profile is the active connection.
    function isProfileConnected(profile) {
        return !!profile && networkService.connectionType === "wifi" && networkService.connection === profile.name;
    }

    // Finds a saved profile by its name.
    function findSavedProfile(name) {
        return root.savedProfiles.find((profile) => {
            return profile.name === name;
        }) || null;
    }

    // Joins a nearby network, asking for a password when needed.
    function selectNetwork(entry) {
        if (networkService.busy || !entry || entry.connected)
            return ;

        const secured = entry.security && entry.security !== "--";
        if (secured && !root.findSavedProfile(entry.ssid)) {
            root.pendingSsid = entry.ssid;
            root.passwordDialogOpen = true;
            return ;
        }
        networkService.connect(entry.ssid, "");
    }

    // Connects with the password from the prompt.
    function submitPassword(password) {
        const ssid = root.pendingSsid;
        root.cancelPassword();
        if (ssid)
            networkService.connect(ssid, password);

    }

    // Closes the password prompt and gives the keys back to the window.
    function cancelPassword() {
        root.passwordDialogOpen = false;
        root.pendingSsid = "";
        keyHandler.forceActiveFocus();
    }

    // Runs the main action for the selected row.
    function activateSelected() {
        const row = root.selectedRow;
        if (!row)
            return ;

        if (root.currentTab === 1) {
            if (!networkService.busy && !root.isProfileConnected(row))
                networkService.connectSaved(row.uuid);

            return ;
        }
        if (root.isConnecting(row))
            networkService.cancelConnection();
        else if (row.connected && !networkService.busy)
            networkService.disconnect(networkService.wifiDevice);
        else
            root.selectNetwork(row);
    }

    // Forgets the selected saved profile.
    function forgetSelected() {
        const row = root.selectedRow;
        if (root.currentTab !== 1 || !row || networkService.busy)
            return ;

        networkService.forgetNetwork(row.uuid);
    }

    // Toggles auto-connect for the selected saved profile.
    function toggleAutoconnect() {
        const row = root.selectedRow;
        if (root.currentTab !== 1 || !row || networkService.busy)
            return ;

        networkService.setAutoconnect(row.uuid, !row.autoconnect);
    }

    // Returns the card for the selected row.
    function selectedItem() {
        if (root.currentTab === 1)
            return savedRepeater.itemAt(root.selectedIndex);

        if (root.connectedNetwork && root.selectedIndex === 0)
            return connectedCard;

        return availableRepeater.itemAt(root.selectedIndex - (root.connectedNetwork ? 1 : 0));
    }

    // Scrolls the current tab so the selected card is visible.
    function scrollToSelected() {
        const item = root.selectedItem();
        const flick = root.currentTab === 0 ? networksFlick : savedFlick;
        if (!item || !flick)
            return ;

        const top = item.mapToItem(flick.contentItem, 0, 0).y;
        const bottom = top + item.height;
        if (top < flick.contentY)
            flick.contentY = Math.max(0, top - Style.Theme.spacingSm);
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = bottom - flick.height + Style.Theme.spacingSm;
    }

    // Handles every key while the window is open.
    function handleKey(event) {
        // The password prompt owns the keys while it is open.
        if (root.passwordDialogOpen)
            return ;

        const ctrl = event.modifiers & Qt.ControlModifier;
        switch (event.key) {
        case Qt.Key_Escape:
            root.close();
            break;
        case Qt.Key_Backspace:
            root.goBack();
            break;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            root.showTab(root.currentTab === 0 ? 1 : 0);
            break;
        case Qt.Key_Up:
            root.moveSelection(-1);
            break;
        case Qt.Key_Down:
            root.moveSelection(1);
            break;
        case Qt.Key_P:
            if (ctrl)
                root.moveSelection(-1);
            else if (!networkService.busy)
                networkService.setWifiEnabled(!networkService.wifiEnabled);
            break;
        case Qt.Key_N:
            if (!ctrl)
                return ;

            root.moveSelection(1);
            break;
        case Qt.Key_S:
            if (networkService.wifiEnabled && !networkService.busy)
                networkService.scan();

            break;
        case Qt.Key_I:
            detailsCard.toggle();
            break;
        case Qt.Key_A:
            root.toggleAutoconnect();
            break;
        case Qt.Key_Delete:
            root.forgetSelected();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.activateSelected();
            break;
        default:
            return ;
        }
        event.accepted = true;
    }

    // Keeps the selection inside the list when networks disappear.
    onCurrentRowsChanged: {
        if (root.selectedIndex >= root.currentRows.length)
            root.selectedIndex = Math.max(0, root.currentRows.length - 1);

    }

    // Network state and backend, polled only while the window is visible.
    Network.NetworkService {
        id: networkService

        active: popup.windowActive
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: root.windowHeight

        // Receives all keys for the window.
        Item {
            id: keyHandler

            anchors.fill: parent
            focus: true
            Keys.onPressed: (event) => {
                return root.handleKey(event);
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: Style.Theme.spacingMd

                // Header with Wi-Fi switch, as in NetworkView.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.Theme.spacingMd

                    Common.PageHeader {
                        title: "󰖩  Network"
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Common.CustomText {
                        text: networkService.wifiEnabled ? "Enabled" : "Disabled"
                        variant: "secondary"
                        color: networkService.wifiEnabled ? Style.Theme.accent : Style.Theme.textSecondary
                    }

                    Common.CustomToggle {
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 30
                        checked: networkService.wifiEnabled
                        enabled: !networkService.busy
                        onClicked: networkService.setWifiEnabled(!networkService.wifiEnabled)
                    }

                }

                // Tabs, as in NetworkView. Tab switches with the keyboard.
                Common.Card {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    outlined: false
                    clickable: false

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 4

                        Repeater {
                            model: root.tabs

                            delegate: Common.Card {
                                id: tabCard

                                required property int index
                                required property string modelData
                                readonly property bool isActive: root.currentTab === index

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                outlined: false
                                clickable: true
                                color: isActive ? Style.Theme.surfaceHover : "transparent"
                                onClicked: root.showTab(index)

                                Common.CustomText {
                                    anchors.centerIn: parent
                                    text: tabCard.modelData
                                    font.pixelSize: 13
                                    font.bold: tabCard.isActive
                                    color: tabCard.isActive ? Style.Theme.textPrimary : Style.Theme.textSecondary
                                }

                            }

                        }

                    }

                }

                // Connection progress and backend messages, as in NetworkView.
                Common.CustomText {
                    Layout.fillWidth: true
                    visible: networkService.busy || networkService.errorMessage.length > 0 || networkService.infoMessage.length > 0
                    text: networkService.errorMessage || (networkService.connecting ? "Connecting to " + networkService.connectingSsid + "..." : networkService.busy ? "Working..." : networkService.infoMessage)
                    color: networkService.errorMessage ? Style.Theme.error : Style.Theme.accent
                    variant: "caption"
                    wrapMode: Text.WordWrap
                }

                // Networks tab: connected network, details and nearby networks.
                Common.CustomFlickable {
                    id: networksFlick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: root.currentTab === 0
                    clip: true
                    contentWidth: width
                    contentHeight: networksLayout.implicitHeight

                    ColumnLayout {
                        id: networksLayout

                        width: networksFlick.width
                        spacing: Style.Theme.spacingSm

                        Common.SectionHeader {
                            text: "Connected network"
                            font.pixelSize: 15
                        }

                        NetworkComponents.NetworkDevice {
                            id: connectedCard

                            Layout.fillWidth: true
                            visible: root.connectedNetwork !== null
                            entry: root.connectedNetwork || ({
                                "ssid": "",
                                "signal": 0
                            })
                            connected: true
                            busy: networkService.busy
                            color: root.currentTab === 0 && root.selectedIndex === 0 ? Style.Theme.surfaceHover : Style.Theme.surface
                            onDisconnectClicked: networkService.disconnect(networkService.wifiDevice)
                        }

                        // Shown when the computer uses Ethernet.
                        Common.Card {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            visible: networkService.connectionType === "ethernet"
                            outlined: false
                            clickable: false

                            Common.CustomText {
                                anchors.centerIn: parent
                                text: "󰈀  Ethernet · Connected"
                                variant: "secondary"
                            }

                        }

                        Common.CustomText {
                            visible: networkService.connectionType !== "ethernet" && root.connectedNetwork === null
                            text: "No connected network"
                            variant: "secondary"
                        }

                        // Press I to show or hide.
                        NetworkComponents.ConnectionDetails {
                            id: detailsCard

                            Layout.fillWidth: true
                            network: networkService
                        }

                        Item {
                            Layout.preferredHeight: Style.Theme.spacingSm
                        }

                        Common.SectionHeader {
                            text: "Available networks"
                            font.pixelSize: 15
                        }

                        Repeater {
                            id: availableRepeater

                            model: popup.windowActive ? root.availableNetworks : []

                            delegate: NetworkComponents.NetworkDevice {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                entry: modelData
                                busy: networkService.busy
                                connecting: root.isConnecting(modelData)
                                color: root.currentTab === 0 && root.selectedIndex === index + (root.connectedNetwork ? 1 : 0) ? Style.Theme.surfaceHover : Style.Theme.surface
                                onConnectClicked: root.selectNetwork(modelData)
                                onCancelClicked: networkService.cancelConnection()
                            }

                        }

                        Common.CustomText {
                            visible: root.availableNetworks.length === 0
                            text: !networkService.wifiEnabled ? "Wi-Fi is disabled · press P to enable" : "No nearby networks found · press S to scan"
                            variant: "secondary"
                        }

                    }

                }

                // Saved tab: saved Wi-Fi profiles, as in NetworkSavedPage.
                Common.CustomFlickable {
                    id: savedFlick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: root.currentTab === 1
                    clip: true
                    contentWidth: width
                    contentHeight: savedLayout.implicitHeight

                    ColumnLayout {
                        id: savedLayout

                        width: savedFlick.width
                        spacing: Style.Theme.spacingSm

                        Common.SectionHeader {
                            text: "Saved networks"
                            font.pixelSize: 15
                        }

                        Common.CustomText {
                            visible: root.savedProfiles.length === 0
                            text: "No saved Wi-Fi networks"
                            variant: "secondary"
                        }

                        Repeater {
                            id: savedRepeater

                            model: popup.windowActive ? root.savedProfiles : []

                            delegate: Common.Card {
                                id: profileCard

                                required property var modelData
                                required property int index
                                readonly property bool isConnected: root.isProfileConnected(modelData)

                                Layout.fillWidth: true
                                Layout.preferredHeight: profileContent.implicitHeight + 24
                                outlined: false
                                clickable: false
                                color: root.currentTab === 1 && root.selectedIndex === index ? Style.Theme.surfaceHover : Style.Theme.surface

                                RowLayout {
                                    id: profileContent

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 12
                                    spacing: 10

                                    Common.CustomText {
                                        text: "󰖩"
                                        font.pixelSize: 22
                                        color: profileCard.isConnected ? Style.Theme.success : Style.Theme.textPrimary
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 3

                                        Common.CustomText {
                                            Layout.fillWidth: true
                                            text: profileCard.modelData.name
                                            font.pixelSize: 13
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }

                                        Common.CustomText {
                                            text: (profileCard.isConnected ? "Connected" : "Saved network") + "  ·  Auto-connect " + (profileCard.modelData.autoconnect ? "on" : "off")
                                            color: profileCard.isConnected ? Style.Theme.success : Style.Theme.textSecondary
                                            font.pixelSize: 11
                                        }

                                    }

                                    Common.CustomToggle {
                                        checked: profileCard.modelData.autoconnect
                                        enabled: !networkService.busy
                                        onToggled: networkService.setAutoconnect(profileCard.modelData.uuid, checked)
                                    }

                                    Common.CustomButton {
                                        Layout.preferredWidth: 96
                                        Layout.preferredHeight: 32
                                        text: profileCard.isConnected ? "Connected" : "Connect"
                                        outlined: true
                                        enabled: !networkService.busy && !profileCard.isConnected
                                        onClicked: networkService.connectSaved(profileCard.modelData.uuid)
                                    }

                                    Common.IconButton {
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        icon: "󰆴"
                                        iconSize: 15
                                        enabled: !networkService.busy
                                        onClicked: networkService.forgetNetwork(profileCard.modelData.uuid)
                                    }

                                }

                            }

                        }

                    }

                }

                // Keyboard shortcut hints.
                Common.KeyHints {
                    Layout.fillWidth: true
                    leftText: root.passwordDialogOpen ? "Tab Show password" : root.currentTab === 0 ? "↑↓ Select  ·  S Scan  ·  P Wi-Fi  ·  I Details  ·  Tab Saved" : "↑↓ Select  ·  A Auto  ·  Del Forget  ·  Tab Networks"
                    rightText: root.passwordDialogOpen ? "Enter Connect  ·  Esc Cancel" : "Enter " + root.selectedActionLabel + "  ·  ⌫ Back  ·  Esc Close"
                }

            }

            // Password prompt above the window content.
            NetworkComponents.NetworkPasswordDialog {
                anchors.fill: parent
                opened: root.passwordDialogOpen
                ssid: root.pendingSsid
                onSubmitted: (password) => {
                    return root.submitPassword(password);
                }
                onCancelled: root.cancelPassword()
            }

        }

    }

}
