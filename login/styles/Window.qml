/**
 * Window.qml
 * ------------------------------------------------------------
 * Login style: the background, dimmed, with a floating terminal window on top
 * that shows system info next to an Arch logo and a prompt that takes the
 * password, like logging in from a kitty window.
 *
 * RESPONSIBILITY:
 * - System info (user, host, OS, kernel, session, uptime) from the system.
 * - The prompt: user name (greeter: Ctrl+← / Ctrl+→ or typed), the password
 *   with dots, the message line and the Caps Lock warning.
 * - Shakes the window on a wrong password.
 *
 * HOW TO MODIFY:
 * - CHANGE THE LOGO: logo below (one string per line).
 * - CHANGE THE INFO ROWS: infoRows below (label, then value).
 * - CHANGE THE WINDOW SIZE: windowWidth; the text size: textSize.
 * - CHANGE THE BACKGROUND: blur and dim on LoginBackground below.
 *
 * NOTE:
 * - Gets ctl, lock, primary and background like every style (Classic.qml).
 * - Keys as in LoginForm: Enter logs in, Esc clears (closes a test or
 *   preview when empty), Ctrl+← / Ctrl+→ switch user in the greeter.
 * - The greeter runs as another user, so colors are the theme's accent,
 *   error and warning from greeter.json (login/Style.qml), not a terminal style.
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
    property real textSize: 18
    property real windowWidth: 860
    property var logo: ["      /\\      ", "     /  \\     ", "    /\\   \\    ", "   /  __  \\   ", "  /  (  )  \\  ", " / __|  |__\\\\ ", "/.`        `.\\"]
    property string host: "localhost"
    property string kernel: ""
    property string osName: "Arch Linux"
    property string uptime: ""
    readonly property bool testing: root.lock ? root.ctl.previewing : root.ctl.testMode
    readonly property bool manual: !root.lock && root.ctl.manualUser
    readonly property string userName: root.lock ? root.ctl.user : root.ctl.currentUser
    readonly property string sessionName: root.lock ? (Quickshell.env("XDG_CURRENT_DESKTOP") || "Hyprland") : (root.ctl.currentSession?.name ?? "")
    readonly property var infoRows: [["os", root.osName], ["kernel", root.kernel], ["session", root.sessionName], ["uptime", root.uptime]]

    function focusPassword() {
        password.forceActiveFocus();
    }

    function dismiss() {
        if (!root.lock)
            root.ctl.openMenu = "";

        corner.powerOpen = false;
        root.focusPassword();
    }

    // "3 hours, 12 minutes" from seconds.
    function readableUptime(seconds) {
        const hours = Math.floor(seconds / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        if (hours > 0)
            return hours + (hours === 1 ? " hour, " : " hours, ") + minutes + " min";

        return minutes + " min";
    }

    Process {
        running: true
        command: ["sh", "-c", "uname -n; uname -r; . /etc/os-release 2>/dev/null; echo \"${PRETTY_NAME:-Arch Linux}\"; cut -d' ' -f1 /proc/uptime"]

        stdout: StdioCollector {
            id: info

            onStreamFinished: {
                const lines = info.text.trim().split("\n");
                root.host = lines[0] || "localhost";
                root.kernel = lines[1] || "";
                root.osName = lines[2] || "Arch Linux";
                root.uptime = root.readableUptime(parseFloat(lines[3] || "0"));
            }
        }

    }

    Connections {
        function onClearPassword() {
            if (root.primary)
                password.text = "";

        }

        function onShake() {
            if (root.primary)
                shakeAnimation.restart();

        }

        function onFocusManualUser() {
            if (root.primary)
                userInput.forceActiveFocus();

        }

        target: root.ctl
        // The lock screen has no focusManualUser signal.
        ignoreUnknownSignals: true
    }

    CapsLockWatcher {
        id: caps

        watching: root.primary
    }

    LoginBackground {
        anchors.fill: parent
        source: root.background
        blur: 0.6
        dim: 0.5
    }

    // A click on empty space closes menus.
    MouseArea {
        anchors.fill: parent
        onClicked: root.dismiss()
    }

    ClockBlock {
        visible: !root.primary
        anchors.centerIn: parent
        bottomGap: 0
    }

    Text {
        visible: root.primary
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Style.px(40)
        text: Qt.formatTime(clock.date, "HH:mm")
        color: Style.text
        font.family: Style.font
        font.pixelSize: Style.px(44)
        font.weight: Font.Light
    }

    // The floating terminal window.
    Rectangle {
        id: window

        visible: root.primary
        anchors.centerIn: parent
        width: Math.min(Style.px(root.windowWidth), parent.width * 0.8)
        height: column.implicitHeight
        radius: Style.px(14)
        color: Qt.rgba(Style.background.r, Style.background.g, Style.background.b, 0.88)
        border.width: 1
        border.color: Style.border
        clip: true

        SequentialAnimation {
            id: shakeAnimation

            NumberAnimation {
                target: offset
                property: "x"
                to: -Style.px(14)
                duration: 50
            }

            NumberAnimation {
                target: offset
                property: "x"
                to: Style.px(14)
                duration: 70
            }

            NumberAnimation {
                target: offset
                property: "x"
                to: -Style.px(8)
                duration: 60
            }

            NumberAnimation {
                target: offset
                property: "x"
                to: 0
                duration: 60
            }

        }

        Column {
            id: column

            width: parent.width

            // Title bar with the three window dots.
            Rectangle {
                width: parent.width
                height: Style.px(38)
                color: Style.surface

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: Style.px(16)
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.px(8)

                    Repeater {
                        model: [Style.error, Style.warning, Style.success]

                        delegate: Rectangle {
                            required property color modelData

                            width: Style.px(12)
                            height: width
                            radius: width / 2
                            color: modelData
                        }

                    }

                }

                Text {
                    anchors.centerIn: parent
                    text: (root.lock ? "locked" : "login") + " — " + root.host
                    color: Style.muted
                    font.family: Style.font
                    font.pixelSize: Style.px(root.textSize * 0.8)
                }

            }

            Item {
                width: 1
                height: Style.px(22)
            }

            // Logo and system info, like fastfetch.
            Row {
                x: Style.px(28)
                spacing: Style.px(28)

                Column {
                    Repeater {
                        model: root.logo

                        delegate: Text {
                            required property string modelData

                            text: modelData
                            color: Style.accent
                            font.family: Style.font
                            font.pixelSize: Style.px(root.textSize)
                        }

                    }

                }

                Column {
                    spacing: Style.px(2)

                    Row {
                        Text {
                            text: root.userName || "user"
                            color: Style.accent
                            font.family: Style.font
                            font.pixelSize: Style.px(root.textSize)
                            font.bold: true
                        }

                        Text {
                            text: "@"
                            color: Style.muted
                            font.family: Style.font
                            font.pixelSize: Style.px(root.textSize)
                        }

                        Text {
                            text: root.host
                            color: Style.accent
                            font.family: Style.font
                            font.pixelSize: Style.px(root.textSize)
                            font.bold: true
                        }

                    }

                    Text {
                        text: "─".repeat(Math.max(8, (root.userName.length + root.host.length + 1)))
                        color: Style.dim
                        font.family: Style.font
                        font.pixelSize: Style.px(root.textSize)
                    }

                    Repeater {
                        model: root.infoRows

                        delegate: Row {
                            required property var modelData

                            visible: modelData[1] !== ""

                            Text {
                                width: Style.px(root.textSize) * 5
                                text: modelData[0]
                                color: Style.muted
                                font.family: Style.font
                                font.pixelSize: Style.px(root.textSize)
                            }

                            Text {
                                text: modelData[1]
                                color: Style.text
                                font.family: Style.font
                                font.pixelSize: Style.px(root.textSize)
                            }

                        }

                    }

                }

            }

            Item {
                width: 1
                height: Style.px(22)
            }

            // The prompt.
            Column {
                x: Style.px(28)
                spacing: Style.px(4)

                Row {
                    Text {
                        text: "❯ "
                        color: Style.accent
                        font.family: Style.font
                        font.pixelSize: Style.px(root.textSize)
                    }

                    Text {
                        text: root.lock ? "unlock " : "login "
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
                        width: Style.px(260)
                        color: Style.accent
                        font.family: Style.font
                        font.pixelSize: Style.px(root.textSize)
                        onTextChanged: {
                            if (!root.lock)
                                root.ctl.manualText = text;

                        }
                        onAccepted: root.focusPassword()
                    }

                }

                Row {
                    Text {
                        text: (root.ctl.awaitingPrompt ? root.ctl.promptText.toLowerCase() : "password") + ": "
                        color: Style.muted
                        font.family: Style.font
                        font.pixelSize: Style.px(root.textSize)
                    }

                    TextInput {
                        id: password

                        width: Style.px(320)
                        color: Style.text
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        cursorVisible: false
                        enabled: !root.ctl.busy
                        focus: root.primary
                        font.family: Style.font
                        font.pixelSize: Style.px(root.textSize)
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

                        // A block cursor right after the dots, blinking like a terminal.
                        Rectangle {
                            id: cursorBlock

                            x: password.cursorRectangle.x + Style.px(2)
                            anchors.verticalCenter: parent.verticalCenter
                            width: Style.px(root.textSize) * 0.6
                            height: Style.px(root.textSize) * 1.1
                            color: root.ctl.busy ? Style.accent : Style.text
                            visible: password.activeFocus

                            SequentialAnimation on opacity {
                                loops: Animation.Infinite
                                running: cursorBlock.visible && !root.ctl.busy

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

                }

                Text {
                    visible: text !== ""
                    text: root.ctl.messageIsError && root.ctl.message.startsWith("Wrong password") ? "✗ " + root.ctl.message.toLowerCase() : root.ctl.message
                    color: root.ctl.messageIsError ? Style.error : Style.muted
                    font.family: Style.font
                    font.pixelSize: Style.px(root.textSize)
                }

                Text {
                    visible: caps.active
                    text: "! caps lock is on"
                    color: Style.warning
                    font.family: Style.font
                    font.pixelSize: Style.px(root.textSize)
                }

                Text {
                    visible: !root.lock && root.ctl.users.length > 1
                    text: "# ctrl+← / ctrl+→ switch user"
                    color: Style.dim
                    font.family: Style.font
                    font.pixelSize: Style.px(root.textSize * 0.8)
                }

            }

            Item {
                width: 1
                height: Style.px(24)
            }

        }

        transform: Translate {
            id: offset
        }

    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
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
