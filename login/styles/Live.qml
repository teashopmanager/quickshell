/**
 * Live.qml
 * ------------------------------------------------------------
 * Login style: your screensaver design (Style › Screensaver) runs live behind
 * a simple login with the time above it. Pick another screensaver and the lock
 * screen follows.
 *
 * RESPONSIBILITY:
 * - Loads features/screensaver/designs/<Design>.qml for the chosen design:
 *   state/screensaver.json on the lock screen, greeter.json in the greeter.
 * - When a design can't load: its own drifting starfield.
 *
 * HOW TO MODIFY:
 * - MORE OR FEWER STARS in the built-in starfield: starCount.
 * - HOW MUCH THE DESIGN IS DIMMED behind the text: dim.
 *
 * NOTE:
 * - Gets ctl, lock, primary and background like every style (Classic.qml);
 *   the background image is only used if the design itself shows it.
 * - The greeter runs as another user; scripts/sync-greeter.sh copies the
 *   designs and a small appearance/ stand-in next to it, so they run there too.
 *   Wallpaper drift shows no images in the greeter (your folder isn't there).
 * - A design file is the design id with a capital letter: starfield -> Starfield.qml.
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
    property int starCount: 160
    property real dim: 0.35
    // The design id from state/screensaver.json on the lock screen.
    property string lockDesign: ""
    // The chosen design id ("" = none, use the starfield).
    readonly property string design: root.lock ? root.lockDesign : (root.ctl?.config?.screensaver?.design ?? "")
    readonly property string designUrl: root.design === "" ? "" : Qt.resolvedUrl("../../features/screensaver/designs/" + root.design.charAt(0).toUpperCase() + root.design.slice(1) + ".qml")
    readonly property bool designShown: designLoader.status === Loader.Ready

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // The lock screen runs as you, so it can read your screensaver choice.
    FileView {
        path: root.lock ? Quickshell.env("HOME") + "/.config/quickshell/state/screensaver.json" : ""
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.lockDesign = String(JSON.parse(text()).design ?? "starfield");
            } catch (error) {
                root.lockDesign = "";
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#05040a"
    }

    // Your screensaver design.
    Loader {
        id: designLoader

        anchors.fill: parent
        active: root.designUrl !== ""
        source: root.designUrl
        onStatusChanged: {
            if (status === Loader.Error)
                console.warn("Live: could not load", root.designUrl, "- using the built-in starfield");
            else if (status === Loader.Ready)
                console.info("Live: showing", root.designUrl);

        }
    }

    // The built-in starfield: stars that drift slowly and twinkle.
    Item {
        anchors.fill: parent
        visible: !root.designShown

        Repeater {
            model: root.designShown ? 0 : root.starCount

            delegate: Rectangle {
                id: star

                required property int index
                readonly property real depth: Math.random()

                width: 1 + star.depth * 2.5
                height: width
                radius: width / 2
                color: "#ffffff"
                y: Math.random() * root.height

                NumberAnimation on x {
                    from: Math.random() * root.width
                    to: Math.random() * root.width - root.width
                    duration: 60000 + (1 - star.depth) * 120000
                    loops: Animation.Infinite
                }

                SequentialAnimation on opacity {
                    loops: Animation.Infinite

                    NumberAnimation {
                        to: 0.25 + star.depth * 0.3
                        duration: 1500 + star.index * 23 % 2500
                        easing.type: Easing.InOutSine
                    }

                    NumberAnimation {
                        to: 0.6 + star.depth * 0.4
                        duration: 1500 + star.index * 31 % 2500
                        easing.type: Easing.InOutSine
                    }

                }

            }

        }

    }

    // Keeps the text readable over any design.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.dim
    }

    // A click on empty space closes menus.
    MouseArea {
        anchors.fill: parent
        onClicked: form.dismiss()
    }

    Column {
        anchors.centerIn: parent
        spacing: Style.px(10)

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Style.text
            font.family: Style.font
            font.pixelSize: Style.px(110)
            font.weight: Font.Light
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(clock.date, "dddd d MMMM")
            color: Style.muted
            font.family: Style.font
            font.pixelSize: Style.px(22)
        }

        Item {
            width: 1
            height: Style.px(24)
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
