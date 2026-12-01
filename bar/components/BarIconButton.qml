/**
 * BarIconButton.qml
 * ------------------------------------------------------------
 * Purpose: a small clickable glyph for expand areas and popouts
 * (previous / next song, ...). Round hover highlight.
 *     BarIconButton { icon: "󰒮"; onClicked: player.previous() }
 *
 * HOW TO MODIFY:
 *   SIZE:  size (px, the round hover area).
 *   COLOR: glyphColor, defaults to the bar text color.
 *   OFF:   active: false dims it and ignores clicks.
 */
import ".."
import QtQuick

Rectangle {
    id: root

    property string icon: ""
    property color glyphColor: BarColors.foreground
    property int size: BarStyle.iconSize + 6
    // Glyph size in px.
    property int iconSize: BarStyle.iconSize - 1
    property bool active: true

    signal clicked()

    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    opacity: active ? 1 : 0.4
    color: mouse.containsMouse && active ? BarColors.hover : "transparent"

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.glyphColor
        font.family: BarStyle.iconFont
        font.pixelSize: root.iconSize
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.active ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.active)
                root.clicked();

        }
    }

}
