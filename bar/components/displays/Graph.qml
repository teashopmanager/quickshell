/**
 * displays/Graph.qml
 * ------------------------------------------------------------
 * Purpose: a module's last values as small bars, newest to the right
 * (edit mode › Display › Graph). BarModule keeps the history (its last
 * historyLength values) and sets value, color and history.
 *
 * HOW TO MODIFY:
 *   barWidth, maxHeight (px); the number of bars is
 *   BarModule.historyLength.
 */
import "../.."
import QtQuick

Row {
    id: root

    property real value: 0
    property color color: BarColors.accent
    property var history: []
    readonly property int barWidth: 3
    readonly property int maxHeight: 14

    spacing: 1
    height: maxHeight

    Repeater {
        model: root.history

        delegate: Rectangle {
            required property real modelData

            anchors.bottom: parent.bottom
            width: root.barWidth
            height: Math.max(2, Math.round(Math.max(0, Math.min(1, modelData)) * root.maxHeight))
            radius: 1
            color: root.color
        }

    }

}
