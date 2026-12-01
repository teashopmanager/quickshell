/**
 * media/variants/Equalizer.qml
 * ------------------------------------------------------------
 * Purpose: small bars that move while music plays (edit mode › Variant ›
 * Equalizer). Not a real spectrum (that would need cava): each bar just
 * bounces at its own speed. Still when paused or when animations are off.
 *
 * HOW TO MODIFY:
 *   bars: how many; speeds: one duration (ms) per bar.
 */
import "../../.."
import QtQuick

Row {
    id: root

    // The media module (set by BarModule).
    property Item module: null
    readonly property bool playing: root.module !== null && (root.module.player?.isPlaying ?? false) && root.module.visible && BarStyle.animate
    readonly property var speeds: [420, 610, 350, 520]
    readonly property int maxHeight: Math.min(14, BarStyle.moduleHeight - 8)
    readonly property color color: root.module && root.module.onColor ? BarColors.onAccent : root.module ? root.module.paint : BarColors.accent

    spacing: 2
    height: maxHeight

    Repeater {
        model: root.speeds.length

        delegate: Rectangle {
            id: bar

            required property int index

            anchors.bottom: parent.bottom
            width: 3
            height: root.maxHeight * 0.4
            radius: 1
            color: root.color

            SequentialAnimation on height {
                running: root.playing
                loops: Animation.Infinite
                onRunningChanged: {
                    if (!running)
                        bar.height = root.maxHeight * 0.4;

                }

                NumberAnimation {
                    to: root.maxHeight
                    duration: root.speeds[bar.index]
                    easing.type: Easing.InOutSine
                }

                NumberAnimation {
                    to: 3
                    duration: root.speeds[bar.index]
                    easing.type: Easing.InOutSine
                }

            }

        }

    }

}
