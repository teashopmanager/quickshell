/**
 * Classic.qml
 * ------------------------------------------------------------
 * Login style: the blurred background, a big clock, the avatar and the
 * password field in the middle (the original greeter and lock screen).
 *
 * HOW TO MODIFY:
 * - Change the background's blur and darkening in LoginBackground below.
 * - ADD A STYLE: copy this file to a new name and add it to ../Styles.js.
 *
 * NOTE:
 * - Every style gets ctl (the greeter or the lock screen), lock (true on
 *   the lock screen), primary (the first screen gets the form, the others
 *   only a clock) and background (a file URL or "").
 */

import ".."
import QtQuick

Item {
    id: root

    property var ctl: null
    property bool lock: false
    property bool primary: true
    property string background: ""

    LoginBackground {
        anchors.fill: parent
        source: root.background
        blur: 0.8
        dim: 0.45
    }

    // A click on empty space closes menus.
    MouseArea {
        anchors.fill: parent
        onClicked: form.dismiss()
    }

    ClockBlock {
        visible: !root.primary
        anchors.centerIn: parent
        bottomGap: 0
    }

    Column {
        visible: root.primary
        anchors.centerIn: parent

        ClockBlock {
            anchors.horizontalCenter: parent.horizontalCenter
        }

        LoginForm {
            id: form

            anchors.horizontalCenter: parent.horizontalCenter
            ctl: root.ctl
            lock: root.lock
            primary: root.primary
            corner: corner
        }
    }

    SessionPicker {
        visible: root.primary
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: Style.px(32)
        ctl: root.ctl
        lock: root.lock
        onPicked: form.focusPassword()
    }

    LoginCorner {
        id: corner

        visible: root.primary
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Style.px(32)
        ctl: root.ctl
        lock: root.lock
        onLayoutSwitched: form.focusPassword()
    }
}
