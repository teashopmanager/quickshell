/**
 * BarSlider.qml
 * ------------------------------------------------------------
 * Purpose: a small horizontal slider for a module's expand area
 * (volume, brightness). Click or drag to set, the fill follows.
 *     expand: Component {
 *         BarSlider { value: root.volume / 100; color: root.paint; onMoved: v => ... }
 *     }
 *
 * HOW TO MODIFY:
 *   LENGTH:  implicitWidth below.
 *   LOOK:    track and fill Rectangles below; the knob is "knob".
 *
 * NOTE: "value" is 0-1. moved(v) is sent while you click or drag; the
 * module sets the real value, which comes back through "value".
 */
import ".."
import QtQuick

Item {
    id: root

    property real value: 0
    property color color: BarColors.accent

    signal moved(real value)

    implicitWidth: 72
    implicitHeight: 14

    // Track.
    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        x: knob.width / 2
        width: parent.width - knob.width
        height: 4
        radius: 2
        color: BarColors.border

        // Filled part.
        Rectangle {
            width: Math.max(0, Math.min(1, root.value)) * parent.width
            height: parent.height
            radius: parent.radius
            color: root.color

            Behavior on width {
                enabled: !mouse.pressed

                NumberAnimation {
                    duration: BarStyle.anim(90)
                }

            }

        }

    }

    Rectangle {
        id: knob

        width: mouse.pressed || mouse.containsMouse ? 12 : 10
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: track.x + Math.max(0, Math.min(1, root.value)) * track.width - width / 2
        color: root.color
        border.width: 2
        border.color: BarColors.base

        Behavior on width {
            NumberAnimation {
                duration: BarStyle.anim(90)
            }

        }

    }

    MouseArea {
        id: mouse

        function send(x) {
            root.moved(Math.max(0, Math.min(1, (x - track.x) / track.width)));
        }

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: (event) => {
            return send(event.x);
        }
        onPositionChanged: (event) => {
            if (pressed)
                send(event.x);

        }
    }

}
