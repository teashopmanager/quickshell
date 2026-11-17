/**
 * Glitch.qml
 * ------------------------------------------------------------
 * Login style: a big clock on black, split into colored copies that glitch now
 * and then (they jump apart, slices tear across, the clock flickers). A wrong
 * password makes it glitch hard and say ACCESS DENIED.
 *
 * RESPONSIBILITY:
 * - Small glitches at random moments, a hard one on a wrong password.
 * - The clock, the date and the login form in the middle.
 *
 * HOW TO MODIFY:
 * - HOW OFTEN IT GLITCHES: minPause and maxPause (ms between glitches).
 * - HOW FAR THE COPIES MOVE: spread.
 * - THE COLORS OF THE COPIES: the theme's error and accent (Style).
 *
 * NOTE:
 * - Gets ctl, lock, primary and background like every style (Classic.qml);
 *   the background image is not used.
 */

import ".."
import QtQuick
import Quickshell

Item {
    id: root

    property var ctl: null
    property bool lock: false
    property bool primary: true
    property string background: ""
    property int minPause: 2500
    property int maxPause: 7000
    property real spread: Style.px(6)
    // How strong the glitch is right now: 0 = calm, 1 = a small glitch, 3 = wrong password.
    property real level: 0
    property bool denied: false

    function glitch(strength) {
        root.level = strength;
        slices.model = 0;
        slices.model = Math.round(3 + strength * 4);
        jitter.restart();
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    Connections {
        function onShake() {
            root.denied = true;
            root.glitch(3);
            deniedTimer.restart();
        }

        target: root.ctl
    }

    Rectangle {
        anchors.fill: parent
        color: "#07070a"
    }

    // Faint scan lines: a 2 px line every 4 px.
    Column {
        anchors.fill: parent
        opacity: 0.06
        spacing: 2

        Repeater {
            model: Math.ceil(root.height / 4)

            delegate: Rectangle {
                width: root.width
                height: 2
                color: "#ffffff"
            }

        }

    }

    // A click on empty space closes menus.
    MouseArea {
        anchors.fill: parent
        onClicked: form.dismiss()
    }

    Column {
        anchors.centerIn: parent
        spacing: Style.px(12)

        // The clock: two colored copies behind the white one.
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: main.implicitWidth
            height: main.implicitHeight

            Text {
                id: redCopy

                text: main.text
                color: Style.error
                opacity: 0.75
                font: main.font
            }

            Text {
                id: blueCopy

                text: main.text
                color: Style.accent
                opacity: 0.75
                font: main.font
            }

            Text {
                id: main

                text: root.denied ? "ACCESS DENIED" : Qt.formatTime(clock.date, "HH:mm")
                color: "#ffffff"
                font.family: Style.font
                font.pixelSize: Style.px(root.denied ? 64 : 120)
                font.bold: true
            }

            // Torn slices across the clock while it glitches.
            Repeater {
                id: slices

                model: 0

                delegate: Rectangle {
                    x: -Style.px(20) + Math.random() * Style.px(40)
                    y: Math.random() * main.height
                    width: main.width * (0.3 + Math.random() * 0.8)
                    height: Style.px(2 + Math.random() * 8)
                    color: Math.random() < 0.5 ? Style.error : Style.accent
                    opacity: root.level > 0 ? 0.8 : 0
                }

            }

        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd d MMMM").toUpperCase()
            color: Style.muted
            font.family: Style.font
            font.pixelSize: Style.px(18)
            font.letterSpacing: Style.px(6)
        }

        Item {
            width: 1
            height: Style.px(30)
            visible: root.primary
        }

        LoginForm {
            id: form

            visible: root.primary
            anchors.horizontalCenter: parent.horizontalCenter
            ctl: root.ctl
            lock: root.lock
            primary: root.primary
            corner: corner
        }

    }

    // The glitch itself: the copies jump around for a moment, then settle.
    SequentialAnimation {
        id: jitter

        loops: Math.round(2 + root.level * 3)
        onFinished: {
            redCopy.x = -root.spread * 0.4;
            redCopy.y = 0;
            blueCopy.x = root.spread * 0.4;
            blueCopy.y = 0;
            main.opacity = 1;
            root.level = 0;
            slices.model = 0;
        }

        ScriptAction {
            script: {
                const far = root.spread * (1 + root.level * 2);
                redCopy.x = -far * Math.random();
                redCopy.y = (Math.random() - 0.5) * far * 0.6;
                blueCopy.x = far * Math.random();
                blueCopy.y = (Math.random() - 0.5) * far * 0.6;
                main.opacity = Math.random() < 0.2 ? 0.4 : 1;
            }
        }

        PauseAnimation {
            duration: 45
        }

    }

    // Waits a random time between small glitches.
    Timer {
        running: true
        repeat: true
        interval: root.minPause
        onTriggered: {
            interval = root.minPause + Math.random() * (root.maxPause - root.minPause);
            if (root.level === 0)
                root.glitch(1);

        }
    }

    Timer {
        id: deniedTimer

        interval: 1600
        onTriggered: root.denied = false
    }

    Component.onCompleted: {
        redCopy.x = -root.spread * 0.4;
        blueCopy.x = root.spread * 0.4;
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
