/**
 * BluetoothWindow.qml
 * ------------------------------------------------------------
 * Keyboard-driven Bluetooth window, opened from Control Menu › Setup.
 *
 * RESPONSIBILITY:
 * - Looks like the Dashboard Bluetooth module: header with power
 *   switch, tabs, status line and device cards.
 * - Devices: connected and available devices, plus scanning.
 * - Saved: paired devices.
 * - Works fully with the keyboard; the mouse still works too.
 *
 * REUSES :
 * - BluetoothService.qml               state and backend
 * - components/BluetoothDevice.qml     device cards and buttons
 *
 * KEYS:
 * - Up / Down, Ctrl+P / Ctrl+N    Select a device
 * - Enter                         Connect / Disconnect / Pair
 * - Delete                        Forget the device (Saved)
 * - S                             Start / stop scanning
 * - P                             Bluetooth on / off
 * - Tab                           Switch between Devices and Saved
 * - Backspace                     Back to the Control Menu
 * - Esc                           Close
 *
 * HOW TO MODIFY:
 * - Change the size with "popups": { "bluetooth": { "width": 560, "height": 640 } }
 *   in state/appearance.json ("setup" sets Audio, Wi-Fi and Bluetooth at once).
 * - Change the device cards in setup/bluetooth/BluetoothDevice.qml.
 *
 * NOTE:
 * - BluetoothService polls only while the window is visible,
 *   and stops scanning when the window closes.
 * - The selected device has the hover background.
 */

import "../../../../appearance" as Style
import "../../../../services/bluetooth" as Bluetooth
import "../../../../ui" as Common
import "./bluetooth" as BluetoothComponents
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    // Window size, excluding the shadow: "bluetooth" (or "setup") in "popups"
    // in state/appearance.json, see appearance/WindowSizes.qml.
    property int windowWidth: Style.WindowSizes.bluetoothWidth
    property int windowHeight: Style.WindowSizes.bluetoothHeight
    // Selected tab: 0 = Devices, 1 = Saved.
    property int currentTab: 0
    // Selected device on the current tab.
    property int selectedIndex: 0
    // Indicates whether the window is open.
    readonly property bool isOpen: popup.isOpen
    // Device lists from the service.
    readonly property var connectedDevices: bluetoothService.connectedDevices || []
    readonly property var availableDevices: bluetoothService.availableDevices || []
    readonly property var savedDevices: bluetoothService.savedDevices || []
    // Selectable devices on the current tab, in display order.
    readonly property var currentDevices: root.currentTab === 0 ? root.connectedDevices.concat(root.availableDevices) : root.savedDevices
    // The selected device, or null.
    readonly property var selectedDevice: root.currentDevices[root.selectedIndex] || null
    // Label for what Enter does on the selected device.
    readonly property string selectedActionLabel: {
        if (!root.selectedDevice)
            return "Select";

        switch (root.sectionOf(root.selectedIndex)) {
        case "connected":
            return "Disconnect";
        case "saved":
            return "Connect";
        default:
            return "Pair";
        }
    }
    // Tabs shown below the header.
    readonly property var tabs: ["Devices", "Saved"]

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()

    // Opens the window on the Devices tab.
    function open() {
        root.currentTab = 0;
        root.selectedIndex = 0;
        popup.open();
        keyHandler.forceActiveFocus();
    }

    // Closes the window.
    function close() {
        popup.close();
    }

    // Closes the window and asks to return to the Control Menu.
    function goBack() {
        root.close();
        root.backRequested();
    }

    // Shows a tab and selects its first device.
    function showTab(tab) {
        root.currentTab = tab;
        root.selectedIndex = 0;
        Qt.callLater(root.scrollToSelected);
    }

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        const count = root.currentDevices.length;
        if (count === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, count - 1));
        Qt.callLater(root.scrollToSelected);
    }

    // Returns "connected", "saved" or "available" for a device on the current tab.
    // On the Saved tab a connected device counts as "connected" (Enter disconnects).
    function sectionOf(index) {
        if (root.currentTab === 1) {
            const device = root.savedDevices[index];
            return device && device.connected ? "connected" : "saved";
        }
        return index < root.connectedDevices.length ? "connected" : "available";
    }

    // Runs the main action for the selected device.
    function activateSelected() {
        const device = root.selectedDevice;
        if (!device || bluetoothService.busy)
            return ;

        switch (root.sectionOf(root.selectedIndex)) {
        case "connected":
            bluetoothService.disconnectDevice(device.address);
            break;
        case "saved":
            bluetoothService.connectDevice(device.address);
            break;
        default:
            bluetoothService.pairDevice(device.address);
            break;
        }
    }

    // Forgets the selected device on the Saved tab.
    function forgetSelected() {
        const device = root.selectedDevice;
        if (!device || bluetoothService.busy || root.currentTab !== 1)
            return ;

        bluetoothService.forgetDevice(device.address);
    }

    // Starts or stops scanning.
    function toggleScan() {
        if (bluetoothService.scanning)
            bluetoothService.stopScan();
        else
            bluetoothService.startScan();
    }

    // Returns the card for the selected device.
    function selectedItem() {
        if (root.currentTab === 1)
            return savedRepeater.itemAt(root.selectedIndex);

        const connectedCount = root.connectedDevices.length;
        return root.selectedIndex < connectedCount ? connectedRepeater.itemAt(root.selectedIndex) : availableRepeater.itemAt(root.selectedIndex - connectedCount);
    }

    // Scrolls the current tab so the selected card is visible.
    function scrollToSelected() {
        const item = root.selectedItem();
        const flick = root.currentTab === 0 ? devicesFlick : savedFlick;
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
            else if (!bluetoothService.busy)
                bluetoothService.setPowered(!bluetoothService.powered);
            break;
        case Qt.Key_N:
            if (!ctrl)
                return ;

            root.moveSelection(1);
            break;
        case Qt.Key_S:
            root.toggleScan();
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

    // Keeps the selection inside the list when devices disappear.
    onCurrentDevicesChanged: {
        if (root.selectedIndex >= root.currentDevices.length)
            root.selectedIndex = Math.max(0, root.currentDevices.length - 1);

    }

    // Bluetooth state and backend, polled only while the window is visible.
    Bluetooth.BluetoothService {
        id: bluetoothService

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

                // Header with power switch, as in BluetoothView.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.Theme.spacingMd

                    Common.PageHeader {
                        title: "󰂯  Bluetooth"
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Common.CustomText {
                        text: bluetoothService.powered ? "Enabled" : "Disabled"
                        variant: "secondary"
                        color: bluetoothService.powered ? Style.Theme.accent : Style.Theme.textSecondary
                    }

                    Common.CustomToggle {
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 30
                        checked: bluetoothService.powered
                        enabled: !bluetoothService.busy
                        onClicked: bluetoothService.setPowered(!bluetoothService.powered)
                    }

                }

                // Tabs, as in BluetoothView. Tab switches with the keyboard.
                Common.Card {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    outlined: false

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
                                    font.bold: tabCard.isActive
                                    color: tabCard.isActive ? Style.Theme.textPrimary : Style.Theme.textSecondary
                                }

                            }

                        }

                    }

                }

                // Progress and backend messages, as in BluetoothView.
                Common.CustomText {
                    Layout.fillWidth: true
                    visible: bluetoothService.busy || bluetoothService.scanning || bluetoothService.errorMessage.length > 0 || bluetoothService.infoMessage.length > 0
                    text: bluetoothService.errorMessage || (bluetoothService.busy ? "Working..." : bluetoothService.scanning ? "Scanning for devices..." : bluetoothService.infoMessage)
                    color: bluetoothService.errorMessage ? Style.Theme.error : Style.Theme.accent
                    variant: "caption"
                    wrapMode: Text.WordWrap
                }

                // Devices tab: connected and available devices.
                Common.CustomFlickable {
                    id: devicesFlick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: root.currentTab === 0
                    clip: true
                    contentWidth: width
                    contentHeight: devicesLayout.implicitHeight

                    ColumnLayout {
                        id: devicesLayout

                        width: devicesFlick.width
                        spacing: Style.Theme.spacingSm

                        Common.SectionHeader {
                            text: "Connected devices"
                            font.pixelSize: 15
                        }

                        Repeater {
                            id: connectedRepeater

                            model: popup.windowActive ? root.connectedDevices : []

                            delegate: BluetoothComponents.BluetoothDevice {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                device: modelData
                                section: "connected"
                                busy: bluetoothService.busy
                                color: root.currentTab === 0 && root.selectedIndex === index ? Style.Theme.surfaceHover : Style.Theme.surface
                                onActionRequested: (action, address) => {
                                    return bluetoothService.disconnectDevice(address);
                                }
                            }

                        }

                        Common.CustomText {
                            visible: root.connectedDevices.length === 0
                            text: bluetoothService.powered ? "No connected devices" : "Bluetooth is disabled"
                            variant: "secondary"
                        }

                        Item {
                            Layout.preferredHeight: Style.Theme.spacingSm
                        }

                        Common.SectionHeader {
                            text: "Available devices"
                            font.pixelSize: 15
                        }

                        Repeater {
                            id: availableRepeater

                            model: popup.windowActive ? root.availableDevices : []

                            delegate: BluetoothComponents.BluetoothDevice {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                device: modelData
                                section: "available"
                                busy: bluetoothService.busy
                                color: root.currentTab === 0 && root.selectedIndex === root.connectedDevices.length + index ? Style.Theme.surfaceHover : Style.Theme.surface
                                onActionRequested: (action, address) => {
                                    return bluetoothService.pairDevice(address);
                                }
                            }

                        }

                        Common.CustomText {
                            visible: root.availableDevices.length === 0
                            text: !bluetoothService.powered ? "Enable Bluetooth to discover devices" : bluetoothService.scanning ? "Searching for Bluetooth devices..." : "No available devices found · press S to scan"
                            variant: "secondary"
                        }

                    }

                }

                // Saved tab: paired devices.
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
                            text: "Saved devices"
                            font.pixelSize: 15
                        }

                        Common.CustomText {
                            visible: !bluetoothService.powered
                            text: "Bluetooth is disabled"
                            variant: "secondary"
                        }

                        Common.CustomText {
                            visible: bluetoothService.powered && root.savedDevices.length === 0
                            text: "No saved Bluetooth devices"
                            variant: "secondary"
                        }

                        Repeater {
                            id: savedRepeater

                            model: popup.windowActive ? root.savedDevices : []

                            delegate: BluetoothComponents.BluetoothDevice {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                device: modelData
                                section: modelData.connected ? "connected" : "saved"
                                busy: bluetoothService.busy
                                color: root.currentTab === 1 && root.selectedIndex === index ? Style.Theme.surfaceHover : Style.Theme.surface
                                onActionRequested: (action, address) => {
                                    if (action === "forget")
                                        bluetoothService.forgetDevice(address);
                                    else if (modelData.connected)
                                        bluetoothService.disconnectDevice(address);
                                    else
                                        bluetoothService.connectDevice(address);
                                }
                            }

                        }

                    }

                }

                // Keyboard shortcut hints.
                Common.KeyHints {
                    Layout.fillWidth: true
                    leftText: root.currentTab === 0 ? "↑↓ Select  ·  S Scan  ·  P Power  ·  Tab Saved" : "↑↓ Select  ·  Del Forget  ·  Tab Devices"
                    rightText: "Enter " + root.selectedActionLabel + "  ·  ⌫ Back  ·  Esc Close"
                }

            }

        }

    }

}
