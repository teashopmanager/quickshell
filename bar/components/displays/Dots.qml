/**
 * displays/Dots.qml
 * ------------------------------------------------------------
 * Purpose: a module's value as five dots, one per 20 % (edit mode ›
 * Display › Dots). BarModule loads it and sets value (0-1) and color.
 *
 * HOW TO MODIFY:
 *   count: number of dots; dot: size in px.
 */
import "../.."
import QtQuick

Grid {
    id: root

    property real value: 0
    property color color: BarColors.accent
    readonly property int count: 5
    readonly property int dot: 6
    // Dots that are lit: 64 % -> 3.
    readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * count)

    rows: BarStyle.vertical ? -1 : 1
    columns: BarStyle.vertical ? 1 : -1
    spacing: 3

    Repeater {
        model: root.count

        delegate: Rectangle {
            required property int index

            width: root.dot
            height: root.dot
            radius: root.dot / 2
            color: index < root.lit ? root.color : BarColors.border

            Behavior on color {
                ColorAnimation {
                    duration: BarStyle.anim(150)
                }

            }

        }

    }

}
