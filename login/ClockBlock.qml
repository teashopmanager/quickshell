import QtQuick
import Quickshell

// Big clock with the date below it.
Column {
    id: root

    property real clockSize: 110
    property real bottomGap: 36

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: Style.text
        font.family: Style.font
        font.pixelSize: Style.px(root.clockSize)
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: clock.date.toLocaleDateString(Qt.locale("en_US"), "dddd MMMM d")
        color: Style.muted
        font.family: Style.font
        font.pixelSize: Style.px(20)
        bottomPadding: Style.px(root.bottomGap)
    }
}
