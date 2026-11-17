/**
 * UserPicker.qml
 * ------------------------------------------------------------
 * Who is logging in. Greeter: avatar and name with ‹ › arrows, a menu of
 * users and "Other user…" (a name field). Lock screen: avatar and your name.
 *
 * NOTE:
 * - ctl is the greeter (greeter.qml) or the lock screen (lock/Lock.qml);
 *   see LoginForm.qml for what each must provide.
 * - Emits passwordFocusRequested when the password field should take focus.
 */

import QtQuick
import QtQuick.Controls

Item {
    id: root

    property var ctl: null
    property bool lock: false
    // Name text size; styles can make it smaller.
    property real nameSize: Style.px(22)
    readonly property bool manual: !root.lock && root.ctl.manualUser
    readonly property bool canCycle: !root.lock && !root.manual && root.ctl.users.length > 1

    signal passwordFocusRequested()

    z: 10
    width: Style.px(460)
    height: Style.px(56)

    Connections {
        target: root.ctl
        enabled: !root.lock
        // The lock screen has no focusManualUser signal.
        ignoreUnknownSignals: true

        function onFocusManualUser() {
            manualField.forceActiveFocus();
        }
    }

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        visible: root.canCycle
        text: "‹"
        color: prevMouse.containsMouse ? Style.text : Style.dim
        font.pixelSize: Style.px(34)

        MouseArea {
            id: prevMouse

            anchors.fill: parent
            anchors.margins: -Style.px(10)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.ctl.cycleUser(-1)
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: Style.px(12)
        visible: !root.manual

        Avatar {
            user: root.lock ? root.ctl.user : root.ctl.currentUser
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.lock ? root.ctl.user : (root.ctl.users[root.ctl.userIndex]?.display ?? "") + (root.ctl.users.length > 0 ? "  󰅀" : "")
            color: nameMouse.containsMouse && !root.lock ? Style.text : "#e6e6e6"
            font.family: Style.font
            font.pixelSize: root.nameSize

            MouseArea {
                id: nameMouse

                anchors.fill: parent
                enabled: !root.lock
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.ctl.openMenu = root.ctl.openMenu === "user" ? "" : "user"
            }
        }
    }

    TextField {
        id: manualField

        anchors.centerIn: parent
        width: Style.px(340)
        visible: root.manual
        placeholderText: "User name"
        placeholderTextColor: Style.dim
        horizontalAlignment: TextInput.AlignHCenter
        color: Style.text
        font.family: Style.font
        font.pixelSize: root.nameSize
        onTextChanged: if (!root.lock) root.ctl.manualText = text
        onAccepted: root.passwordFocusRequested()
        Keys.onEscapePressed: {
            if (root.ctl.users.length > 0) {
                root.ctl.manualUser = false;
                root.passwordFocusRequested();
            }
        }

        background: Item {
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: Style.px(2)
                color: manualField.activeFocus ? Style.text : Style.border
            }
        }
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.canCycle
        text: "›"
        color: nextMouse.containsMouse ? Style.text : Style.dim
        font.pixelSize: Style.px(34)

        MouseArea {
            id: nextMouse

            anchors.fill: parent
            anchors.margins: -Style.px(10)
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.ctl.cycleUser(1)
        }
    }

    DropMenu {
        visible: !root.lock && root.ctl.openMenu === "user"
        x: (root.width - width) / 2
        y: root.height + Style.px(8)

        Repeater {
            model: root.lock ? [] : root.ctl.users

            delegate: MenuRow {
                required property var modelData
                required property int index

                icon: "󰀄"
                text: modelData.display
                selected: !root.ctl.manualUser && index === root.ctl.userIndex
                onClicked: {
                    root.ctl.manualUser = false;
                    root.ctl.userIndex = index;
                    root.ctl.openMenu = "";
                    root.ctl.resetAuth();
                }
            }
        }

        MenuRow {
            icon: "󰏫"
            text: "Other user…"
            selected: !root.lock && root.ctl.manualUser
            onClicked: {
                root.ctl.manualUser = true;
                root.ctl.openMenu = "";
                root.ctl.resetAuth();
                root.ctl.focusManualUser();
            }
        }
    }
}
