/**
 * displays/Steps.qml
 * ------------------------------------------------------------
 * Purpose: a module's value as five rising bars, like a signal meter
 * (edit mode › Display › Steps). BarModule loads it and sets value
 * (0-1) and color.
 *
 * HOW TO MODIFY:
 *   count, barWidth and the height step (minHeight + index * step).
 */
import "../.."
import QtQuick

Row {
    id: root

    property real value: 0
    property color color: BarColors.accent
    readonly property int count: 5
    readonly property int barWidth: 3
    readonly property int minHeight: 4
    readonly property real step: 2.5
    readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * count)

    spacing: 2
    height: minHeight + (count - 1) * step

    Repeater {
        model: root.count

        delegate: Rectangle {
            required property int index

            anchors.bottom: parent.bottom
            width: root.barWidth
            height: root.minHeight + index * root.step
            radius: 1
            color: index < root.lit ? root.color : BarColors.border

            Behavior on color {
                ColorAnimation {
                    duration: BarStyle.anim(150)
                }

            }

        }

    }

}
