/**
 * AudioWindow.qml
 * ------------------------------------------------------------
 * Keyboard-driven audio window, opened from Control Menu › Setup.
 *
 * RESPONSIBILITY:
 * - Looks like the Dashboard Audio module: header, tabs, cards.
 * - Overview: output, input and application volumes.
 * - Devices: output and input devices.
 * - Works fully with the keyboard; the mouse still works too.
 *
 * REUSES :
 * - AudioService.qml              state and backend
 * - components/VolumeControl.qml  output and input volume
 * - components/ApplicationVolumeControl.qml
 * - components/AudioDeviceItem.qml
 *
 * KEYS:
 * - Up / Down, Ctrl+P / Ctrl+N    Select a row
 * - Left / Right                  Volume -5 / +5 (Shift: 1)
 * - Enter, Space or M             Mute / unmute (Overview)
 * - Enter                         Use the device (Devices)
 * - Tab                           Switch between Overview and Devices
 * - Backspace                     Back to the Control Menu
 * - Esc                           Close
 *
 * HOW TO MODIFY:
 * - Change the size with "popups": { "audio": { "width": 560, "height": 640 } }
 *   in state/appearance.json ("setup" sets Audio, Wi-Fi and Bluetooth at once).
 * - Change volumeStep to change how much Left / Right adjusts.
 * - Change the reused components in services/audio and setup/audio.
 *
 * NOTE:
 * - AudioService polls only while the window is visible.
 * - The selected row has the hover background; the default
 *   device keeps its accent border from AudioDeviceItem.
 */

import "../../../../ui" as Common
import "../../../../services/audio" as Audio
import "../../../../appearance" as Style
import "./audio" as AudioComponents
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    // Window size, excluding the shadow: "audio" (or "setup") in "popups"
    // in state/appearance.json, see appearance/WindowSizes.qml.
    property int windowWidth: Style.WindowSizes.audioWidth
    property int windowHeight: Style.WindowSizes.audioHeight
    // Volume change for Left / Right (Shift uses 1).
    property int volumeStep: 5
    // Selected page: "overview" or "devices".
    property string currentPage: "overview"
    // Selected row on the current page.
    property int selectedIndex: 0
    // Indicates whether the window is open.
    readonly property bool isOpen: popup.isOpen
    // Number of selectable rows on the current page.
    readonly property int rowCount: root.currentPage === "overview" ? 2 + audioService.applications.length : audioService.outputs.length + audioService.inputs.length
    // Tabs shown below the header.
    readonly property var tabs: [{
        "title": "Overview",
        "page": "overview"
    }, {
        "title": "Devices",
        "page": "devices"
    }]

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()

    // Opens the window on the Overview page.
    function open() {
        root.currentPage = "overview";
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

    // Shows a page and selects its first row.
    function showPage(page) {
        root.currentPage = page;
        root.selectedIndex = 0;
        Qt.callLater(root.scrollToSelected);
    }

    // Switches between Overview and Devices.
    function switchPage() {
        root.showPage(root.currentPage === "overview" ? "devices" : "overview");
    }

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        if (root.rowCount === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, root.rowCount - 1));
        Qt.callLater(root.scrollToSelected);
    }

    // Returns the application on an Overview row, or null.
    function applicationAt(index) {
        return index >= 2 ? audioService.applications[index - 2] || null : null;
    }

    // Changes the volume of the selected Overview row.
    function adjustVolume(delta) {
        if (root.currentPage !== "overview")
            return ;

        if (root.selectedIndex === 0) {
            audioService.setVolume("output", audioService.outputVolume + delta);
        } else if (root.selectedIndex === 1) {
            audioService.setVolume("input", audioService.inputVolume + delta);
        } else {
            const application = root.applicationAt(root.selectedIndex);
            if (application)
                audioService.setApplicationVolume(application.id, Number(application.volume) + delta);

        }
    }

    // Mutes or unmutes the selected Overview row.
    function toggleMuteSelected() {
        if (root.currentPage !== "overview")
            return ;

        if (root.selectedIndex === 0) {
            audioService.toggleMute("output");
        } else if (root.selectedIndex === 1) {
            audioService.toggleMute("input");
        } else {
            const application = root.applicationAt(root.selectedIndex);
            if (application)
                audioService.toggleApplicationMute(application.id);

        }
    }

    // Enter: mute on Overview, use the device on Devices.
    function activateSelected() {
        if (root.currentPage === "overview") {
            root.toggleMuteSelected();
            return ;
        }
        const outputCount = audioService.outputs.length;
        const isOutput = root.selectedIndex < outputCount;
        const device = isOutput ? audioService.outputs[root.selectedIndex] : audioService.inputs[root.selectedIndex - outputCount];
        if (device && !device.default)
            audioService.selectDevice(isOutput ? "output" : "input", device.name);

    }

    // Returns the card for the selected row.
    function selectedItem() {
        if (root.currentPage === "overview") {
            if (root.selectedIndex === 0)
                return outputCard;

            if (root.selectedIndex === 1)
                return inputCard;

            return applicationRepeater.itemAt(root.selectedIndex - 2);
        }
        const outputCount = audioService.outputs.length;
        return root.selectedIndex < outputCount ? outputRepeater.itemAt(root.selectedIndex) : inputRepeater.itemAt(root.selectedIndex - outputCount);
    }

    // Scrolls the current page so the selected card is visible.
    function scrollToSelected() {
        const item = root.selectedItem();
        const flick = root.currentPage === "overview" ? overviewFlick : devicesFlick;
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
        const step = (event.modifiers & Qt.ShiftModifier) ? 1 : root.volumeStep;
        switch (event.key) {
        case Qt.Key_Escape:
            root.close();
            break;
        case Qt.Key_Backspace:
            root.goBack();
            break;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            root.switchPage();
            break;
        case Qt.Key_Up:
            root.moveSelection(-1);
            break;
        case Qt.Key_Down:
            root.moveSelection(1);
            break;
        case Qt.Key_P:
            if (!ctrl)
                return ;

            root.moveSelection(-1);
            break;
        case Qt.Key_N:
            if (!ctrl)
                return ;

            root.moveSelection(1);
            break;
        case Qt.Key_Left:
            root.adjustVolume(-step);
            break;
        case Qt.Key_Right:
            root.adjustVolume(step);
            break;
        case Qt.Key_M:
            root.toggleMuteSelected();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            root.activateSelected();
            break;
        default:
            return ;
        }
        event.accepted = true;
    }

    // Keeps the selection inside the list when rows disappear.
    onRowCountChanged: {
        if (root.selectedIndex >= root.rowCount)
            root.selectedIndex = Math.max(0, root.rowCount - 1);

    }

    // Audio state and backend, polled only while the window is visible.
    Audio.AudioService {
        id: audioService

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

                // Header, as in AudioControlView.
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.Theme.spacingSm

                    Common.Card {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        outlined: false

                        Common.CustomText {
                            anchors.centerIn: parent
                            text: "󰕾"
                            color: Style.Theme.accent
                            font.pixelSize: 22
                        }

                    }

                    Common.PageHeader {
                        title: "Audio Control"
                        description: "SYSTEM AUDIO"
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Style.Theme.border
                }

                // Tabs, as in AudioControlView. Tab switches with the keyboard.
                Common.Card {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    outlined: false
                    color: Style.Theme.surface

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 4
                        spacing: 4

                        Repeater {
                            model: root.tabs

                            delegate: Common.Card {
                                id: tabCard

                                required property var modelData
                                readonly property bool isActive: root.currentPage === modelData.page

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                outlined: false
                                clickable: true
                                color: isActive ? Style.Theme.surfaceHover : Style.Theme.surface
                                onClicked: root.showPage(modelData.page)

                                Common.CustomText {
                                    anchors.centerIn: parent
                                    text: tabCard.modelData.title
                                    font.bold: tabCard.isActive
                                    color: tabCard.isActive ? Style.Theme.textPrimary : Style.Theme.textSecondary
                                }

                            }

                        }

                    }

                }

                // Overview: output, input and applications.
                Common.CustomFlickable {
                    id: overviewFlick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: root.currentPage === "overview"
                    clip: true
                    contentWidth: width
                    contentHeight: overviewLayout.implicitHeight

                    ColumnLayout {
                        id: overviewLayout

                        width: overviewFlick.width
                        spacing: Style.Theme.spacingMd

                        Common.SectionHeader {
                            text: "Output"
                        }

                        Common.Card {
                            id: outputCard

                            Layout.fillWidth: true
                            implicitHeight: outputControl.implicitHeight + 24
                            outlined: true
                            color: root.selectedIndex === 0 ? Style.Theme.surfaceHover : Style.Theme.surface

                            AudioComponents.VolumeControl {
                                id: outputControl

                                anchors.fill: parent
                                anchors.margins: 12
                                title: "OUTPUT VOLUME"
                                volume: audioService.outputVolume
                                muted: audioService.outputMuted
                                icon: "󰕾"
                                mutedIcon: "󰝟"
                                onVolumeRequested: (value) => {
                                    return audioService.setVolume("output", value);
                                }
                                onMuteRequested: audioService.toggleMute("output")
                            }

                        }

                        Common.SectionHeader {
                            text: "Input"
                        }

                        Common.Card {
                            id: inputCard

                            Layout.fillWidth: true
                            implicitHeight: inputControl.implicitHeight + 24
                            outlined: true
                            color: root.selectedIndex === 1 ? Style.Theme.surfaceHover : Style.Theme.surface

                            AudioComponents.VolumeControl {
                                id: inputControl

                                anchors.fill: parent
                                anchors.margins: 12
                                title: "INPUT VOLUME"
                                volume: audioService.inputVolume
                                muted: audioService.inputMuted
                                icon: "󰍬"
                                mutedIcon: "󰍭"
                                onVolumeRequested: (value) => {
                                    return audioService.setVolume("input", value);
                                }
                                onMuteRequested: audioService.toggleMute("input")
                            }

                        }

                        Common.SectionHeader {
                            text: "Applications"
                        }

                        Common.CustomText {
                            Layout.fillWidth: true
                            visible: audioService.applications.length === 0
                            text: "No applications are currently playing audio."
                            variant: "secondary"
                        }

                        Repeater {
                            id: applicationRepeater

                            model: popup.windowActive ? audioService.applications : []

                            delegate: Common.Card {
                                id: applicationCard

                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                implicitHeight: applicationControl.implicitHeight + 32
                                outlined: true
                                color: root.selectedIndex === applicationCard.index + 2 ? Style.Theme.surfaceHover : Style.Theme.surface

                                AudioComponents.ApplicationVolumeControl {
                                    id: applicationControl

                                    anchors.fill: parent
                                    anchors.margins: 16
                                    application: applicationCard.modelData
                                    audio: audioService
                                }

                            }

                        }

                    }

                }

                // Devices: outputs and inputs.
                Common.CustomFlickable {
                    id: devicesFlick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: root.currentPage === "devices"
                    clip: true
                    contentWidth: width
                    contentHeight: devicesLayout.implicitHeight

                    ColumnLayout {
                        id: devicesLayout

                        width: devicesFlick.width
                        spacing: Style.Theme.spacingSm

                        Common.SectionHeader {
                            text: "Output Devices"
                        }

                        Common.CustomText {
                            Layout.fillWidth: true
                            visible: audioService.outputs.length === 0
                            text: "No output devices available."
                            variant: "secondary"
                        }

                        Repeater {
                            id: outputRepeater

                            model: popup.windowActive ? audioService.outputs : []

                            delegate: AudioComponents.AudioDeviceItem {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                device: modelData
                                kind: "output"
                                color: root.currentPage === "devices" && root.selectedIndex === index ? Style.Theme.surfaceHover : Style.Theme.surface
                                onDeviceSelected: (name) => {
                                    return audioService.selectDevice("output", name);
                                }
                            }

                        }

                        Item {
                            Layout.preferredHeight: Style.Theme.spacingSm
                        }

                        Common.SectionHeader {
                            text: "Input Devices"
                        }

                        Common.CustomText {
                            Layout.fillWidth: true
                            visible: audioService.inputs.length === 0
                            text: "No input devices available."
                            variant: "secondary"
                        }

                        Repeater {
                            id: inputRepeater

                            model: popup.windowActive ? audioService.inputs : []

                            delegate: AudioComponents.AudioDeviceItem {
                                required property var modelData
                                required property int index

                                Layout.fillWidth: true
                                device: modelData
                                kind: "input"
                                color: root.currentPage === "devices" && root.selectedIndex === audioService.outputs.length + index ? Style.Theme.surfaceHover : Style.Theme.surface
                                onDeviceSelected: (name) => {
                                    return audioService.selectDevice("input", name);
                                }
                            }

                        }

                    }

                }

                // Keyboard shortcut hints.
                Common.KeyHints {
                    Layout.fillWidth: true
                    leftText: root.currentPage === "overview" ? "↑↓ Select  ·  ←→ Volume  ·  Tab Devices" : "↑↓ Select  ·  Tab Overview"
                    rightText: (root.currentPage === "overview" ? "Enter Mute" : "Enter Use") + "  ·  ⌫ Back  ·  Esc Close"
                }

            }

        }

    }

}
