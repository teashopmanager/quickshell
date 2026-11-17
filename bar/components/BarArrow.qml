import QtQuick
import QtQuick.Shapes
/**
 * BarArrow.qml
 * ------------------------------------------------------------
 * A powerline arrow at one end of a group: a triangle with its base on the
 * segment and its tip pointing away from it. BarGroup places one at the start,
 * the end, or both.
 */
Item {
    id: arrow

    // Everything comes from BarGroup.
    property bool atStart: true
    property color behindColor: "transparent"
    property color fill: "transparent"
    property bool vertical: false
    property int size: 0

    x: !arrow.vertical && !atStart ? parent.width - arrow.size : 0
    y: arrow.vertical && !atStart ? parent.height - arrow.size : 0
    width: arrow.vertical ? parent.width : arrow.size
    height: arrow.vertical ? arrow.size : parent.height

    Rectangle {
        anchors.fill: parent
        color: arrow.behindColor
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: path

            readonly property real w: arrow.width
            readonly property real h: arrow.height
            readonly property bool v: arrow.vertical
            readonly property bool s: arrow.atStart

            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: arrow.fill
            startX: v ? 0 : (s ? w : 0)
            startY: v ? (s ? h : 0) : 0

            PathLine {
                x: path.v ? path.w / 2 : (path.s ? 0 : path.w)
                y: path.v ? (path.s ? 0 : path.h) : path.h / 2
            }
            PathLine {
                x: path.v ? path.w : (path.s ? path.w : 0)
                y: path.v ? (path.s ? path.h : 0) : path.h
            }
            PathLine {
                x: path.startX
                y: path.startY
            }
        }
    }
}
