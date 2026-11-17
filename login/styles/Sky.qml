/**
 * Sky.qml
 * ------------------------------------------------------------
 * Login style: the background is the weather outside right now. Rain falls,
 * snow drifts, clouds pass, the sun or the moon shines, fog lies low and a
 * storm flashes, by day or by night. The time and weather sit top left, the
 * login in the middle.
 *
 * RESPONSIBILITY:
 * - The sky color for the weather and the time of day.
 * - One layer per kind of weather: drops, flakes, clouds, sun or moon, fog, flashes.
 *
 * HOW TO MODIFY:
 * - CHANGE A SKY COLOR: skyColors below (kind, then day and night).
 * - MORE OR FEWER DROPS AND FLAKES: dropCount, flakeCount.
 * - TRY A WEATHER: set forceKind to clear, cloudy, fog, rain, snow or storm.
 *
 * NOTE:
 * - Gets ctl, lock, primary and background like every style (Classic.qml);
 *   the background image is not used, the sky is drawn instead.
 * - Without a place or network it shows a calm, clear sky.
 * - The weather itself comes from ../Weather.qml.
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
    property int dropCount: 140
    property int flakeCount: 90
    // "" = the real weather; a kind name shows that weather instead.
    property string forceKind: ""
    readonly property string kind: root.forceKind !== "" ? root.forceKind : weather.kind(weather.currentCode)
    readonly property bool night: !weather.isDay
    readonly property var skyColors: ({
        "clear": ["#5d8fc9", "#0d1424"],
        "cloudy": ["#7d8b99", "#1a1f27"],
        "fog": ["#9aa3ab", "#22262b"],
        "rain": ["#56636f", "#12171d"],
        "snow": ["#a9b7c4", "#1e2430"],
        "storm": ["#3c4450", "#0b0e13"]
    })
    readonly property color sky: root.skyColors[root.kind][root.night ? 1 : 0]

    Weather {
        id: weather

        ctl: root.ctl
        lock: root.lock
        days: 0
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    Rectangle {
        anchors.fill: parent
        color: root.sky

        Behavior on color {
            ColorAnimation {
                duration: 1500
            }

        }

    }

    // Sun by day, moon by night, when the sky is clear or a bit cloudy.
    Rectangle {
        visible: root.kind === "clear" || root.kind === "cloudy"
        x: parent.width * 0.72
        y: parent.height * 0.14
        width: Math.min(parent.width, parent.height) * 0.12
        height: width
        radius: width / 2
        color: root.night ? "#e9e4d6" : "#ffe7a3"
        opacity: root.kind === "cloudy" ? 0.5 : 0.95
    }

    // Clouds that drift slowly across.
    Repeater {
        model: root.kind === "clear" ? 2 : root.kind === "fog" ? 0 : 6

        delegate: Rectangle {
            id: cloud

            required property int index
            readonly property real size: root.width * (0.18 + (index % 3) * 0.07)

            width: cloud.size
            height: cloud.size * 0.38
            radius: height / 2
            y: root.height * (0.08 + (index * 0.11) % 0.45)
            color: root.night ? "#2b323d" : "#e8edf2"
            opacity: root.kind === "storm" || root.kind === "rain" ? 0.55 : 0.75

            NumberAnimation on x {
                from: -cloud.size - cloud.index * root.width * 0.18
                to: root.width + cloud.size
                duration: 90000 + cloud.index * 17000
                loops: Animation.Infinite
            }

        }

    }

    // Rain (and storm): thin lines that fall at a slant.
    Repeater {
        model: root.kind === "rain" || root.kind === "storm" ? root.dropCount : 0

        delegate: Rectangle {
            id: drop

            required property int index
            readonly property real startX: Math.random() * root.width * 1.2

            width: 2
            height: 14 + Math.random() * 16
            color: root.night ? "#7f93ab" : "#d7e3ef"
            opacity: 0.6
            rotation: 12

            NumberAnimation on y {
                from: -40 - Math.random() * root.height
                to: root.height + 40
                duration: 650 + Math.random() * 500
                loops: Animation.Infinite
            }

            NumberAnimation on x {
                from: drop.startX
                to: drop.startX - root.height * 0.2
                duration: 650 + Math.random() * 500
                loops: Animation.Infinite
            }

        }

    }

    // Snow: soft dots that fall slowly and sway.
    Repeater {
        model: root.kind === "snow" ? root.flakeCount : 0

        delegate: Rectangle {
            id: flake

            required property int index
            readonly property real startX: Math.random() * root.width

            width: 3 + Math.random() * 4
            height: width
            radius: width / 2
            color: "#ffffff"
            opacity: 0.85

            NumberAnimation on y {
                from: -20 - Math.random() * root.height
                to: root.height + 20
                duration: 7000 + Math.random() * 6000
                loops: Animation.Infinite
            }

            SequentialAnimation on x {
                loops: Animation.Infinite

                NumberAnimation {
                    from: flake.startX
                    to: flake.startX + 30
                    duration: 2200 + flake.index * 13
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    from: flake.startX + 30
                    to: flake.startX
                    duration: 2200 + flake.index * 13
                    easing.type: Easing.InOutSine
                }

            }

        }

    }

    // Fog: wide pale bands low over the ground.
    Repeater {
        model: root.kind === "fog" ? 4 : 0

        delegate: Rectangle {
            id: band

            required property int index

            width: root.width * 1.6
            height: root.height * 0.16
            radius: height / 2
            y: root.height * (0.45 + band.index * 0.12)
            color: root.night ? "#3a4048" : "#dfe3e6"
            opacity: 0.35

            SequentialAnimation on x {
                loops: Animation.Infinite

                NumberAnimation {
                    from: -root.width * 0.4
                    to: -root.width * 0.1
                    duration: 20000 + band.index * 4000
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    from: -root.width * 0.1
                    to: -root.width * 0.4
                    duration: 20000 + band.index * 4000
                    easing.type: Easing.InOutSine
                }

            }

        }

    }

    // Storm: the whole sky flashes now and then.
    Rectangle {
        id: flash

        anchors.fill: parent
        color: "#ffffff"
        opacity: 0

        SequentialAnimation {
            id: flashAnimation

            NumberAnimation {
                target: flash
                property: "opacity"
                to: 0.55
                duration: 60
            }

            NumberAnimation {
                target: flash
                property: "opacity"
                to: 0
                duration: 120
            }

            NumberAnimation {
                target: flash
                property: "opacity"
                to: 0.35
                duration: 50
            }

            NumberAnimation {
                target: flash
                property: "opacity"
                to: 0
                duration: 400
            }

        }

        Timer {
            running: root.kind === "storm"
            repeat: true
            interval: 4000 + Math.random() * 6000
            onTriggered: {
                interval = 4000 + Math.random() * 6000;
                flashAnimation.restart();
            }
        }

    }

    // A light shade so the text always reads.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: root.night ? 0.15 : 0.25
    }

    // A click on empty space closes menus.
    MouseArea {
        anchors.fill: parent
        onClicked: form.dismiss()
    }

    // Top left: the time and the weather in words.
    Column {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Style.px(48)
        spacing: Style.px(4)

        Text {
            text: Qt.formatTime(clock.date, "HH:mm")
            color: "#ffffff"
            font.family: Style.font
            font.pixelSize: Style.px(root.primary ? 88 : 64)
            font.weight: Font.Light
        }

        Text {
            text: Qt.formatDate(clock.date, "dddd d MMMM")
            color: Qt.rgba(1, 1, 1, 0.8)
            font.family: Style.font
            font.pixelSize: Style.px(22)
        }

        Text {
            visible: weather.known
            text: weather.glyph(weather.currentCode) + "  " + weather.currentTemp + "° " + weather.describe(weather.currentCode) + (weather.place?.name ? " · " + weather.place.name : "")
            color: Qt.rgba(1, 1, 1, 0.8)
            font.family: Style.font
            font.pixelSize: Style.px(20)
        }

    }

    LoginForm {
        id: form

        visible: root.primary
        anchors.centerIn: parent
        ctl: root.ctl
        lock: root.lock
        primary: root.primary
        corner: corner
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
