/**
 * displays/Bar.qml
 * ------------------------------------------------------------
 * Purpose: a module's value as a small horizontal gauge (edit mode ›
 * Display › Bar, and Bar + text which keeps the value next to it).
 * BarModule loads it and sets value (0-1) and color.
 *
 * HOW TO MODIFY:
 *   SIZE: length and thickness below (a vertical bar uses the bar's width).
 */
import "../.."
import QtQuick

Item {
    id: root

    property real value: 0
    property color color: BarColors.accent
    readonly property int length: BarStyle.vertical ? BarStyle.moduleHeight - 10 : 44
    readonly property int thickness: 6

    implicitWidth: length
    implicitHeight: thickness

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: BarColors.border

        Rectangle {
            width: Math.max(height, parent.width * Math.max(0, Math.min(1, root.value)))
            height: parent.height
            radius: height / 2
            color: root.color

            Behavior on width {
                NumberAnimation {
                    duration: BarStyle.anim(200)
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

}
