/**
 * theme/variants/Swatches.qml
 * ------------------------------------------------------------
 * Purpose: the theme's first colors as small dots (edit mode › Variant ›
 * Swatches), so you see the palette instead of the name.
 *
 * HOW TO MODIFY:
 *   count: how many colors; dot: size in px.
 */
import "../../.."
import QtQuick

Row {
    id: root

    // The theme module (set by BarModule).
    property Item module: null
    readonly property int count: 5
    readonly property int dot: 8

    spacing: 3

    Repeater {
        model: root.module ? root.module.colors.slice(0, root.count) : []

        delegate: Rectangle {
            required property var modelData

            anchors.verticalCenter: parent.verticalCenter
            width: root.dot
            height: root.dot
            radius: root.dot / 2
            color: modelData[1]
            border.width: 1
            border.color: BarColors.border
        }

    }

}
