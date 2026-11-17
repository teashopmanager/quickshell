/**
 * WebAppWindow.qml
 * ------------------------------------------------------------
 * Form that turns a website into an app, opened from Control Menu › Install ›
 * Web App.
 *
 * RESPONSIBILITY:
 * - Asks for a name, a URL and an optional icon URL.
 * - Creates a launcher in ~/.local/share/applications through
 *   install.sh, so the web app shows up in the App Launcher.
 * - The web app opens in a Chromium-based browser in app mode
 *   (its own window, no tabs or address bar), like Omarchy.
 *
 * KEYS:
 * - Tab / Shift+Tab, Up / Down    Move between fields
 * - Enter                         Next field; create on the last one
 * - Ctrl+Enter                    Create from any field
 * - Left (empty Name field)       Back to the Control Menu
 * - Esc                           Close
 *
 * HOW TO MODIFY:
 * - Change the window size under "popups" › "webapp" in
 *   state/appearance.json.
 * - Change the browser list or the launcher format in install.sh.
 *
 * NOTE:
 * - "https://" is added when the URL has no scheme.
 * - A PNG icon URL works best, e.g. from
 *   https://dashboardicons.com (Omarchy uses the same site).
 * - Without an icon URL the generic web icon is used.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Path to the backend script next to this file.
    readonly property string scriptPath: Qt.resolvedUrl("install.sh").toString().replace(/^file:\/\//, "")
    // Window size from state/appearance.json (popups.webapp).
    readonly property int windowWidth: Style.WindowSizes.size("webapp", "width", 520)
    readonly property int windowHeight: Style.WindowSizes.size("webapp", "height", 400)
    // Index of the focused field: 0 name, 1 URL, 2 icon URL.
    property int fieldIndex: 0
    // Status shown below the form.
    property string message: ""
    property bool failed: false
    property bool busy: false
    // The form fields, in order.
    readonly property var fields: [nameField, urlField, iconField]

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()

    // Opens an empty form.
    function open() {
        nameField.clear();
        urlField.clear();
        iconField.clear();
        root.message = "";
        root.failed = false;
        root.focusField(0);
        popup.open();
        Qt.callLater(() => {
            return root.focusField(0);
        });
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

    // Gives a field keyboard focus.
    function focusField(index) {
        root.fieldIndex = Math.max(0, Math.min(index, root.fields.length - 1));
        root.fields[root.fieldIndex].focusInput();
    }

    // Checks the form and creates the web app.
    function create() {
        if (root.busy)
            return ;

        const name = nameField.text.trim();
        const url = urlField.text.trim();
        if (name === "") {
            root.failed = true;
            root.message = "Enter a name";
            root.focusField(0);
            return ;
        }
        if (url === "") {
            root.failed = true;
            root.message = "Enter a URL";
            root.focusField(1);
            return ;
        }
        root.busy = true;
        root.failed = false;
        root.message = "Creating " + name + "...";
        createProcess.appName = name;
        createProcess.command = ["bash", root.scriptPath, "webapp", name, url, iconField.text.trim()];
        createProcess.running = true;
    }

    // Shared key handling for all fields.
    function handleKey(event, index) {
        const ctrl = event.modifiers & Qt.ControlModifier;
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && ctrl) {
            root.create();
            event.accepted = true;
        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Down) {
            root.focusField(index + 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Up) {
            root.focusField(index - 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            root.close();
            event.accepted = true;
        } else if (event.key === Qt.Key_Left && index === 0 && nameField.text === "") {
            root.goBack();
            event.accepted = true;
        }
    }

    // Enter moves on, and creates the web app on the last field.
    function acceptField(index) {
        if (index < root.fields.length - 1)
            root.focusField(index + 1);
        else
            root.create();
    }

    // Creates the launcher through install.sh.
    Process {
        id: createProcess

        property string appName: ""
        property string errorText: ""

        onExited: (code) => {
            root.busy = false;
            if (code === 0) {
                root.failed = false;
                root.message = createProcess.appName + " was created. Find it in the App Launcher.";
                closeTimer.restart();
            } else {
                root.failed = true;
                root.message = createProcess.errorText !== "" ? createProcess.errorText : "Could not create the web app";
            }
        }

        stderr: StdioCollector {
            onStreamFinished: createProcess.errorText = this.text.trim().split("\n").pop() || ""
        }

    }

    // Closes the window shortly after a successful create.
    Timer {
        id: closeTimer

        interval: 1500
        onTriggered: root.close()
    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: root.windowHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            Common.CustomText {
                Layout.fillWidth: true
                text: "󰖟  Install Web App"
                font.pixelSize: Style.Theme.fontLarge
                font.bold: true
                wrapMode: Text.NoWrap
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: "Opens a website in its own window and adds it to the App Launcher."
                variant: "secondary"
                wrapMode: Text.WordWrap
            }

            Common.CustomTextField {
                id: nameField

                Layout.fillWidth: true
                icon: "󰑕"
                placeholder: "Name, e.g. Youtube"
                onKeyPressed: (event) => {
                    return root.handleKey(event, 0);
                }
                onAccepted: root.acceptField(0)
            }

            Common.CustomTextField {
                id: urlField

                Layout.fillWidth: true
                icon: "󰌷"
                placeholder: "URL, e.g. https://youtube.com"
                onKeyPressed: (event) => {
                    return root.handleKey(event, 1);
                }
                onAccepted: root.acceptField(1)
            }

            Common.CustomTextField {
                id: iconField

                Layout.fillWidth: true
                icon: "󰋩"
                placeholder: "Icon URL (PNG, optional)"
                onKeyPressed: (event) => {
                    return root.handleKey(event, 2);
                }
                onAccepted: root.acceptField(2)
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: root.message
                variant: "caption"
                color: root.failed ? Style.Theme.error : Style.Theme.accent
                wrapMode: Text.WordWrap
                visible: root.message !== ""
            }

            Item {
                Layout.fillHeight: true
            }

            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "Tab Next field  ·  ← Back"
                rightText: "Ctrl+Enter Create  ·  Esc Close"
            }

        }

    }

}
