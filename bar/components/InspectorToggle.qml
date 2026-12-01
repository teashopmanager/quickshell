/**
 * InspectorToggle.qml
 * ------------------------------------------------------------
 * Purpose: an on/off row in the edit mode inspector ("Hover card",
 * "Pulse when low"). The whole row is clickable.
 *     InspectorToggle { text: "Hover card"; key: "H"; checked: true; onToggled: ... }
 *
 * HOW TO MODIFY:
 *   SIZE:  the switch is 30 x 17 px (track) below.
 *   NOTE:  "note" is a muted text after the label, e.g. "off for the whole bar".
 */
import ".."
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property string text: ""
    property string key: ""
    property string note: ""
    property bool checked: true
    // false = drawn dimmed and not clickable (off for the whole bar).
    property bool available: true

    signal toggled()

    implicitHeight: 26
    radius: 6
    color: mouse.containsMouse && root.available ? BarColors.hover : "transparent"
    opacity: available ? 1 : 0.5

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        spacing: 6

        Text {
            visible: root.key !== ""
            text: root.key
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 2
        }

        Text {
            text: root.text
            color: BarColors.foreground
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 1
        }

        Text {
            Layout.fillWidth: true
            text: root.note
            elide: Text.ElideRight
            color: BarColors.muted
            font.family: BarStyle.font
            font.pixelSize: BarStyle.fontSize - 2
        }

        // The switch.
        Rectangle {
            implicitWidth: 30
            implicitHeight: 17
            radius: height / 2
            color: root.checked && root.available ? BarColors.accent : BarColors.border

            Rectangle {
                width: 13
                height: 13
                radius: 6.5
                y: 2
                x: root.checked && root.available ? parent.width - width - 2 : 2
                color: BarColors.base

                Behavior on x {
                    NumberAnimation {
                        duration: BarStyle.anim(120)
                    }

                }

            }

            Behavior on color {
                ColorAnimation {
                    duration: BarStyle.anim(120)
                }

            }

        }

    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.available)
                root.toggled();

        }
    }

}
