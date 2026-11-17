/**
 * Profile.qml
 * ------------------------------------------------------------
 * Login style: you on the left (picture, a greeting for the time of day,
 * your name and the password), the day on the right (time, date and the
 * weather for the next days), over the dimmed background.
 *
 * RESPONSIBILITY:
 * - Greeting by the hour: good morning, afternoon, evening or night.
 * - Profile picture from AccountsService (or ~/.face on the lock screen),
 *   the first letter of the name when there is none.
 * - The weather for your place (../Weather.qml); hidden when it is unknown
 *   or there is no network.
 *
 * HOW TO MODIFY:
 * - CHANGE THE GREETINGS: greeting() below.
 * - MORE OR FEWER WEATHER DAYS: forecastDays.
 * - CHANGE THE BACKGROUND: blur and dim on LoginBackground below.
 * - CHANGE A WEATHER GLYPH: glyph() in ../Weather.qml.
 *
 * NOTE:
 * - Gets ctl, lock, primary and background like every style (Classic.qml).
 * - Where the place comes from: see ../Weather.qml.
 * - Keys as in LoginForm: Enter logs in, Esc clears, Ctrl+← / Ctrl+→ switch user.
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
    property int forecastDays: 3
    readonly property string userName: root.lock ? root.ctl.user : root.ctl.currentUser
    readonly property string displayName: {
        if (!root.lock) {
            const entry = root.ctl.users?.[root.ctl.userIndex];
            if (entry && !root.ctl.manualUser)
                return entry.display;

        }
        return root.userName;
    }

    function greeting(hour) {
        if (hour < 5)
            return "Good night";

        if (hour < 12)
            return "Good morning";

        if (hour < 18)
            return "Good afternoon";

        return "Good evening";
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    Weather {
        id: weather

        ctl: root.ctl
        lock: root.lock
        active: root.primary
        days: root.forecastDays
    }

    LoginBackground {
        anchors.fill: parent
        source: root.background
        blur: 0.7
        dim: 0.5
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

    // Left: you.
    Row {
        visible: root.primary
        anchors.left: parent.left
        anchors.leftMargin: parent.width * 0.08
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.px(36)

        // Profile picture, or the first letter of the name.
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Style.px(150)
            height: width
            radius: width / 2
            color: Style.accent
            border.width: Style.px(4)
            border.color: Qt.rgba(1, 1, 1, 0.35)
            clip: true

            Text {
                anchors.centerIn: parent
                visible: picture.status !== Image.Ready
                text: (root.displayName || "?").charAt(0).toUpperCase()
                color: Style.background
                font.family: Style.font
                font.pixelSize: parent.width * 0.42
                font.bold: true
            }

            Image {
                id: picture

                anchors.fill: parent
                anchors.margins: parent.border.width
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                source: root.userName === "" ? "" : root.lock ? "file://" + Quickshell.env("HOME") + "/.face" : "file:///var/lib/AccountsService/icons/" + root.userName
            }

        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.px(4)

            Text {
                text: root.greeting(clock.date.getHours())
                color: Style.muted
                font.family: Style.font
                font.pixelSize: Style.px(22)
            }

            Text {
                text: root.displayName
                color: Style.text
                font.family: Style.font
                font.pixelSize: Style.px(46)
            }

            Item {
                width: 1
                height: Style.px(14)
            }

            LoginForm {
                id: form

                showUser: false
                ctl: root.ctl
                lock: root.lock
                primary: root.primary
                corner: corner
            }

            Text {
                visible: !root.lock && root.ctl.users.length > 1
                topPadding: Style.px(8)
                text: "Ctrl+← / Ctrl+→ switch user"
                color: Style.dim
                font.family: Style.font
                font.pixelSize: Style.px(15)
            }

        }

    }

    // Right: the day.
    Column {
        visible: root.primary
        anchors.right: parent.right
        anchors.rightMargin: parent.width * 0.08
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.px(6)

        Text {
            anchors.right: parent.right
            text: Qt.formatTime(clock.date, "HH:mm")
            color: Style.text
            font.family: Style.font
            font.pixelSize: Style.px(96)
            font.weight: Font.Light
        }

        Text {
            anchors.right: parent.right
            text: Qt.formatDate(clock.date, "dddd d MMMM")
            color: Style.muted
            font.family: Style.font
            font.pixelSize: Style.px(22)
        }

        Item {
            width: 1
            height: Style.px(18)
            visible: weather.forecast.length > 0
        }

        // Now, then the next days.
        Row {
            anchors.right: parent.right
            visible: weather.forecast.length > 0
            spacing: Style.px(26)

            Column {
                spacing: Style.px(2)

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: weather.glyph(weather.currentCode)
                    color: Style.accent
                    font.family: Style.font
                    font.pixelSize: Style.px(30)
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: weather.currentTemp + "°"
                    color: Style.text
                    font.family: Style.font
                    font.pixelSize: Style.px(20)
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: weather.place?.name ?? "now"
                    color: Style.dim
                    font.family: Style.font
                    font.pixelSize: Style.px(14)
                }

            }

            Repeater {
                model: weather.forecast.slice(0, root.forecastDays)

                delegate: Column {
                    required property var modelData

                    spacing: Style.px(2)

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: weather.glyph(modelData.code)
                        color: Style.muted
                        font.family: Style.font
                        font.pixelSize: Style.px(30)
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.high + "°"
                        color: Style.text
                        font.family: Style.font
                        font.pixelSize: Style.px(20)
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.day
                        color: Style.dim
                        font.family: Style.font
                        font.pixelSize: Style.px(14)
                    }

                }

            }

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
