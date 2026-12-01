/**
 * clock/variants/Analog.qml
 * ------------------------------------------------------------
 * Purpose: a small clock face (edit mode › Variant › Analog). The hour
 * hand in the text color, the minute hand in the module's color.
 * Redrawn once a minute (when the time changes), nothing runs between.
 *
 * HOW TO MODIFY:
 *   size: px across; hands: length and width of the Rectangles below.
 */
import "../../.."
import QtQuick

Item {
    id: root

    // The clock module (set by BarModule).
    property Item module: null
    readonly property int size: Math.min(BarStyle.moduleHeight - 4, BarStyle.iconSize + 6)
    readonly property date now: root.module ? root.module.now : new Date()
    readonly property color ink: root.module && root.module.onColor ? BarColors.onAccent : BarColors.foreground
    readonly property color hand: root.module && root.module.onColor ? BarColors.onAccent : root.module ? root.module.paint : BarColors.accent

    implicitWidth: size
    implicitHeight: size

    // Face.
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 1.5
        border.color: BarColors.muted
    }

    // Hour hand.
    Rectangle {
        x: (root.size - width) / 2
        y: root.size / 2 - height
        width: 2
        height: root.size * 0.26
        radius: 1
        color: root.ink
        transformOrigin: Item.Bottom
        rotation: (root.now.getHours() % 12) * 30 + root.now.getMinutes() / 2
    }

    // Minute hand.
    Rectangle {
        x: (root.size - width) / 2
        y: root.size / 2 - height
        width: 1.5
        height: root.size * 0.38
        radius: 1
        color: root.hand
        transformOrigin: Item.Bottom
        rotation: root.now.getMinutes() * 6
    }

}
