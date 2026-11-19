/**
 * Starfield.qml
 * ------------------------------------------------------------
 * Screensaver design: stars flying toward you.
 *
 * HOW TO MODIFY:
 * - HOW MANY STARS: count.
 * - HOW FAST: speed (depth per second; 0.025 = from far away to you in 40 s).
 * - THE COLORS: near (close stars, textPrimary) and far (the accent color).
 *
 * NOTE:
 * - Light on the computer: each star is a tiny Rectangle that flies out from
 *   the center with Animators (render thread). JavaScript only runs when a
 *   star is done and a new one starts, a few times per second in total.
 * - A star sits on an arm turned toward its direction, so one XAnimator
 *   moves it outward; easing InCubic makes it speed up like real perspective.
 */

import "../../../appearance" as Style
import QtQuick

Item {
    id: root

    // Number of stars.
    property int count: 50
    // Depth per second a star travels (1 = from far away to you in 1 s).
    property real speed: 0.025
    readonly property color near: Style.Theme.textPrimary
    readonly property color far: Style.Theme.accent
    // px from the center for a star at depth 1 and offset 1.
    readonly property real spread: Math.max(width, height) * 0.25
    // A star is gone once it is this far from the center (a corner).
    readonly property real reach: Math.sqrt(width * width + height * height) / 2 + 4
    // Side of a star at its biggest (px); smaller ones are scaled down.
    readonly property real dotSize: 3.5

    // Size of a star (px) at depth z (1 = far away, 0 = at the screen).
    function sizeAt(z) {
        return (1 - z) * 3 + 0.5;
    }

    // Sends a star on its way: far away, or (first) anywhere along its path.
    function launch(star, first) {
        let offset = 0;
        let zStart = 1;
        let zEnd = 1;
        do {
            const sx = Math.random() * 2 - 1;
            const sy = Math.random() * 2 - 1;
            offset = Math.sqrt(sx * sx + sy * sy);
            star.rotation = Math.atan2(sy, sx) * 180 / Math.PI;
            // The depth where the star leaves the screen.
            zEnd = Math.max(0.02, offset * root.spread / root.reach);
            zStart = first ? zEnd + Math.random() * (1 - zEnd) : 1;
        } while (zStart - zEnd < 0.01)
        star.fly(offset * root.spread / zStart, offset * root.spread / zEnd, root.sizeAt(zStart) / root.dotSize, root.sizeAt(zEnd) / root.dotSize, zStart < 0.35 ? 1 : 0, zEnd < 0.35 ? 1 : 0, (zStart - zEnd) / root.speed * 1000);
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    Repeater {
        // Wait for the real size, the paths depend on it.
        model: root.width > 0 && root.height > 0 ? root.count : 0

        // An arm from the center, turned toward the star's direction.
        Item {
            id: star

            // Flies from fromR to toR px out, growing and turning to the near color.
            function fly(fromR, toR, fromScale, toScale, fromNear, toNear, ms) {
                flight.stop();
                outward.from = fromR;
                outward.to = toR;
                grow.from = fromScale;
                grow.to = toScale;
                warm.from = fromNear;
                warm.to = toNear;
                outward.duration = ms;
                grow.duration = ms;
                warm.duration = ms;
                flight.start();
            }

            x: root.width / 2
            y: root.height / 2
            Component.onCompleted: root.launch(star, true)

            Item {
                id: body

                Rectangle {
                    width: root.dotSize
                    height: root.dotSize
                    x: -width / 2
                    y: -height / 2
                    // Keep the square upright.
                    rotation: -star.rotation
                    color: root.far
                }

                Rectangle {
                    id: nearDot

                    width: root.dotSize
                    height: root.dotSize
                    x: -width / 2
                    y: -height / 2
                    rotation: -star.rotation
                    color: root.near
                    opacity: 0
                }
            }

            ParallelAnimation {
                id: flight

                onFinished: root.launch(star, false)

                XAnimator {
                    id: outward

                    target: body
                    easing.type: Easing.InCubic
                }

                ScaleAnimator {
                    id: grow

                    target: body
                }

                OpacityAnimator {
                    id: warm

                    target: nearDot
                    easing.type: Easing.InQuart
                }
            }
        }
    }
}
