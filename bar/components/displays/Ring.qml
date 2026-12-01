/**
 * displays/Ring.qml
 * ------------------------------------------------------------
 * Purpose: a module's value as a ring that fills clockwise from the top
 * (edit mode › Display › Ring). It replaces the icon; the value stays
 * next to it. BarModule loads it and sets value (0-1) and color.
 *
 * HOW TO MODIFY:
 *   SIZE:  size and lineWidth below.
 */
import "../.."
import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property real value: 0
    property color color: BarColors.accent
    readonly property int size: BarStyle.iconSize + 4
    readonly property real lineWidth: 2.5
    readonly property real radius: (size - lineWidth) / 2
    // The drawn part, animated toward value.
    property real shown: value

    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // Track.
        ShapePath {
            strokeColor: BarColors.border
            strokeWidth: root.lineWidth
            fillColor: "transparent"

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: 0
                sweepAngle: 360
            }

        }

        // Value.
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.lineWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.radius
                radiusY: root.radius
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.shown))
            }

        }

    }

    Behavior on shown {
        NumberAnimation {
            duration: BarStyle.anim(250)
            easing.type: Easing.OutCubic
        }

    }

}
