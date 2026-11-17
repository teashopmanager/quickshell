/**
 * Terminal.qml
 * ------------------------------------------------------------
 * Login style that looks like a text console: "login:" and "Password:"
 * lines in the login font, the password hidden like on a TTY.
 * Ignores the background image.
 *
 * HOW TO MODIFY:
 * - Change the first line (system name) in the issue Process below.
 * - Change the text size with textSize.
 *
 * NOTE:
 * - Gets ctl, lock, primary and background like every style (Classic.qml).
 * - Keys as in LoginForm: Enter logs in, Esc clears (closes a test or
 *   preview when empty), Ctrl+← / Ctrl+→ switch user in the greeter.
 * - The session pill and status row stay as in the other styles.
 */

import ".."
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var ctl: null
    property bool lock: false
    property bool primary: true
    property string background: ""
    property real textSize: 22
    // "Arch Linux 6.17.1-arch1-1 (tty1)" and the host name, from uname.
    property string issue: "Arch Linux"
    property string host: "localhost"
    readonly property bool testing: root.lock ? root.ctl.previewing : root.ctl.testMode
    readonly property bool manual: !root.lock && root.ctl.manualUser
    readonly property string userName: root.lock ? root.ctl.user : root.ctl.currentUser

    function focusPassword() {
        password.forceActiveFocus();
    }

    function dismiss() {
        if (!root.lock)
            root.ctl.openMenu = "";

        corner.powerOpen = false;
        root.focusPassword();
    }

    Process {
        running: true
        command: ["uname", "-n", "-r"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split(/\s+/);
                root.host = parts[0] || "localhost";
                root.issue = "Arch Linux " + (parts[1] || "") + " (tty1)";
            }
        }
    }

    Connections {
        target: root.ctl
        // The lock screen has no focusManualUser signal.
        ignoreUnknownSignals: true

        function onClearPassword() {
            if (root.primary)
                password.text = "";

        }

        function onFocusManualUser() {
            if (root.primary)
                userInput.forceActiveFocus();

        }
    }

    CapsLockWatcher {
        id: caps

        watching: root.primary
    }

    LoginBackground {
        anchors.fill: parent
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.dismiss()
    }

    Column {
        visible: root.primary
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Style.px(48)
        spacing: Style.px(6)

        Text {
            text: root.issue
            color: Style.muted
            font.family: Style.font
            font.pixelSize: Style.px(root.textSize)
        }

        Item {
            width: 1
            height: Style.px(root.textSize)
        }

        // login: <user>   (greeter: Ctrl+← / Ctrl+→ or "Other user…" to change)
        Row {
            Text {
                text: root.host + " login: "
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.px(root.textSize)
            }

            Text {
                visible: !root.manual
                text: root.userName
                color: Style.accent
                font.family: Style.font
                font.pixelSize: Style.px(root.textSize)
            }

            TextInput {
                id: userInput

                visible: root.manual
                width: Style.px(320)
                color: Style.accent
                font.family: Style.font
                font.pixelSize: Style.px(root.textSize)
                onTextChanged: if (!root.lock) root.ctl.manualText = text
                onAccepted: root.focusPassword()
            }
        }

        // Password: (nothing is shown while typing, like a real TTY)
        Row {
            Text {
                text: (root.ctl.awaitingPrompt ? root.ctl.promptText : "Password") + ": "
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.px(root.textSize)
            }

            Rectangle {
                id: cursorBlock

                width: Style.px(root.textSize) * 0.6
                height: Style.px(root.textSize) * 1.1
                color: Style.text
                visible: password.activeFocus && !root.ctl.busy

                SequentialAnimation on opacity {
                    loops: Animation.Infinite
                    running: cursorBlock.visible

                    NumberAnimation {
                        to: 0
                        duration: 0
                    }

                    PauseAnimation {
                        duration: 530
                    }

                    NumberAnimation {
                        to: 1
                        duration: 0
                    }

                    PauseAnimation {
                        duration: 530
                    }
                }
            }
        }

        Item {
            width: 1
            height: Style.px(root.textSize) * 0.5
        }

        Text {
            visible: text !== ""
            text: root.ctl.messageIsError && root.ctl.message.startsWith("Wrong password") ? "Login incorrect" : root.ctl.message
            color: root.ctl.messageIsError ? Style.error : Style.muted
            font.family: Style.font
            font.pixelSize: Style.px(root.textSize)
        }

        Text {
            visible: caps.active
            text: "Caps Lock is on"
            color: Style.warning
            font.family: Style.font
            font.pixelSize: Style.px(root.textSize)
        }

        Text {
            visible: !root.lock && root.ctl.users.length > 1
            topPadding: Style.px(root.textSize)
            text: "Ctrl+← / Ctrl+→ switch user"
            color: Style.dim
            font.family: Style.font
            font.pixelSize: Style.px(root.textSize) * 0.75
        }
    }

    // The hidden password input that takes the keys.
    TextInput {
        id: password

        width: 1
        height: 1
        opacity: 0
        echoMode: TextInput.NoEcho
        enabled: !root.ctl.busy
        focus: root.primary
        onAccepted: root.ctl.submit(text)
        Keys.onEscapePressed: {
            const menuOpen = (!root.lock && root.ctl.openMenu !== "") || corner.powerOpen;
            if (menuOpen) {
                root.dismiss();
            } else if (text !== "") {
                text = "";
            } else if (root.testing) {
                if (root.lock)
                    root.ctl.unlock();
                else
                    Qt.quit();
            } else if (!root.lock) {
                root.ctl.resetAuth();
            }
        }
        Keys.onPressed: (event) => {
            if (!root.lock && (event.modifiers & Qt.ControlModifier)) {
                if (event.key === Qt.Key_Left) {
                    root.ctl.cycleUser(-1);
                    event.accepted = true;
                }
                if (event.key === Qt.Key_Right) {
                    root.ctl.cycleUser(1);
                    event.accepted = true;
                }
            }
        }
        Component.onCompleted: {
            if (root.primary)
                forceActiveFocus();

        }
    }

    Text {
        visible: !root.primary
        anchors.centerIn: parent
        text: root.issue
        color: Style.dim
        font.family: Style.font
        font.pixelSize: Style.px(root.textSize)
    }

    SessionPicker {
        visible: root.primary
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Style.px(32)
        ctl: root.ctl
        lock: root.lock
        onPicked: root.focusPassword()
    }

    LoginCorner {
        id: corner

        visible: root.primary
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Style.px(32)
        ctl: root.ctl
        lock: root.lock
        onLayoutSwitched: root.focusPassword()
    }
}
