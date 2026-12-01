/**
 * InspectorChip.qml
 * ------------------------------------------------------------
 * Purpose: one choice in the edit mode inspector (a look, "Icon", a
 * button). Highlighted when it is the current choice, a small press
 * effect when clicked.
 *     InspectorChip { text: "Chip"; key: "3"; current: true; onClicked: ... }
 *
 * HOW TO MODIFY:
 *   SIZE:   chipHeight and the padding in implicitWidth below. In a grid,
 *           set Layout.fillWidth and every chip gets the same width.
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
    // The current choice comes from the style, not from this module.
    property bool fromStyle: false
    readonly property int chipHeight: 24

    signal clicked()

    implicitWidth: row.implicitWidth + 18
    implicitHeight: chipHeight
    radius: chipHeight / 2
    color: current ? Qt.rgba(BarColors.accent.r, BarColors.accent.g, BarColors.accent.b, 0.22) : mouse.containsMouse ? BarColors.hover : "transparent"
    border.width: 1
    border.color: current ? BarColors.accent : mouse.containsMouse ? BarColors.muted : BarColors.border
    scale: mouse.pressed ? 0.95 : 1

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 5

        Text {
            visible: root.key !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.key
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 2
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.current ? BarColors.accent : BarColors.foreground
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 1
            font.bold: root.current
            font.italic: root.fromStyle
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
            duration: BarStyle.anim(100)
        }

    }

    Behavior on scale {
        NumberAnimation {
            duration: BarStyle.anim(80)
        }

    }

}
