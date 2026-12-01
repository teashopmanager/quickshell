/**
 * InspectorChip.qml
 * ------------------------------------------------------------
 * Purpose: one choice in the edit mode inspector (a look, "Icon only",
 * a button). Rounded, highlighted when it is the current choice.
 *     InspectorChip { text: "Chip"; key: "3"; current: true; onClicked: ... }
 *
 * HOW TO MODIFY:
 *   SIZE:   padding and height below.
 *   COLORS: from BarColors (accent for the current choice).
 */
import ".."
import QtQuick

Rectangle {
    id: root

    property string text: ""
    // Keyboard shortcut shown before the text ("" = none).
    property string key: ""
    property bool current: false
    // A choice that is the style's default, not set for this module.
    property bool fromStyle: false

    signal clicked()

    implicitWidth: row.implicitWidth + 16
    implicitHeight: row.implicitHeight + 8
    radius: height / 2
    color: current ? Qt.rgba(BarColors.accent.r, BarColors.accent.g, BarColors.accent.b, 0.22) : mouse.containsMouse ? BarColors.hover : "transparent"
    border.width: 1
    border.color: current ? BarColors.accent : BarColors.border

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 5

        Text {
            visible: root.key !== ""
            text: root.key
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.text + (root.fromStyle ? " ·" : "")
            color: root.current ? BarColors.accent : BarColors.foreground
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize
            font.bold: root.current
        }

    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Behavior on color {
        ColorAnimation {
            duration: BarStyle.anim(120)
        }

    }

}
