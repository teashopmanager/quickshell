/**
 * Lanterns.qml
 * ------------------------------------------------------------
 * Screensaver design: glowing paper lanterns rise slowly into a night sky
 * over dark hills. Far lanterns are small and dim, near ones big and bright;
 * each one sways and flickers a little.
 *
 * HOW TO MODIFY:
 * - MORE OR FEWER LANTERNS: count.
 * - HOW FAST THEY RISE: speed (screen heights per minute for a near lantern).
 * - THE COLORS: glow, paper, sky and hills. Set useAccent to true for the
 *   theme's accent color instead of warm orange.
 * - HOW MUCH THEY SWAY: sway (part of the screen width).
 *
 * NOTE:
 * - Light on the computer: every lantern is painted once into its own small
 *   picture (repainted only when it starts over), and then only moved,
 *   faded and flickered with Animators (render thread). The sky, the stars
 *   and the hills are painted once.
 */

import "../../../appearance" as Style
import QtQuick

Item {
    id: root

    property int count: 46
    property real speed: 0.55
    property bool useAccent: false
    property real sway: 0.048
    readonly property color glow: root.useAccent ? Style.Theme.accent : "#ef9f27"
    property color paper: "#fac775"
    property color sky: "#0b0f22"
    property color hills: "#05070f"
    readonly property real unit: Math.min(width, height)

    function rgba(c, alpha) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + alpha.toFixed(3) + ")";
    }

    // Lanterns fade as they get high up (y: 0 = top, 1 = bottom).
    function heightFade(y) {
        return 0.25 + 0.75 * Math.max(0, Math.min(1, y));
    }

    // Sends a lantern up from below the screen (or anywhere, at the start).
    function launch(lantern, first) {
        const y0 = first ? Math.random() * 1.1 : 1.05 + Math.random() * 0.3;
        const yEnd = -0.1;
        lantern.depth = Math.random();
        lantern.x = Math.random() * root.width;
        lantern.y = y0 * root.height;
        lantern.opacity = root.heightFade(y0);
        lantern.repaint();
        // Near lanterns rise faster.
        const perSecond = (0.3 + lantern.depth * 0.7) * root.speed / 60;
        lantern.rise(yEnd * root.height, root.heightFade(yEnd), (y0 - yEnd) / perSecond * 1000);
    }

    Rectangle {
        anchors.fill: parent
        color: root.sky
    }

    // Stars in three groups that twinkle out of step.
    Repeater {
        model: 3

        Item {
            id: starGroup

            required property int index

            anchors.fill: parent
            opacity: 0.6

            Repeater {
                model: 40

                Rectangle {
                    readonly property real side: Math.random() < 0.9 ? 1 : 2

                    x: Math.random() * root.width
                    y: Math.random() * root.height * 0.75
                    width: side
                    height: side
                    color: Qt.rgba(1, 1, 1, 0.45)
                }
            }

            SequentialAnimation {
                running: true
                loops: Animation.Infinite

                OpacityAnimator {
                    target: starGroup
                    to: 0.12
                    duration: 2600 + starGroup.index * 700
                    easing.type: Easing.InOutSine
                }

                OpacityAnimator {
                    target: starGroup
                    to: 1
                    duration: 2600 + starGroup.index * 700
                    easing.type: Easing.InOutSine
                }
            }
        }
    }

    Repeater {
        // Wait for the real size, the paths depend on it.
        model: root.width > 0 && root.height > 0 ? root.count : 0

        // Rises (y) and fades with height (opacity).
        Item {
            id: lantern

            // 0 = far away, 1 = close.
            property real depth: 0.5
            readonly property real size: root.unit * (0.008 + lantern.depth * 0.028)

            function repaint() {
                art.requestPaint();
            }

            function rise(toY, toOpacity, ms) {
                riseAnimation.stop();
                up.from = lantern.y;
                up.to = toY;
                dim.from = lantern.opacity;
                dim.to = toOpacity;
                up.duration = ms;
                dim.duration = ms;
                riseAnimation.start();
            }

            // Far lanterns behind near ones.
            z: lantern.depth
            Component.onCompleted: root.launch(lantern, true)

            ParallelAnimation {
                id: riseAnimation

                onFinished: root.launch(lantern, false)

                YAnimator {
                    id: up

                    target: lantern
                }

                OpacityAnimator {
                    id: dim

                    target: lantern
                }
            }

            // Sways from side to side.
            Item {
                id: swayer

                readonly property real amount: root.width * root.sway
                readonly property int halfTime: 11000 + Math.random() * 3000

                x: -amount

                SequentialAnimation {
                    running: true
                    loops: Animation.Infinite

                    XAnimator {
                        target: swayer
                        from: -swayer.amount
                        to: swayer.amount
                        duration: swayer.halfTime
                        easing.type: Easing.InOutSine
                    }

                    XAnimator {
                        target: swayer
                        from: swayer.amount
                        to: -swayer.amount
                        duration: swayer.halfTime
                        easing.type: Easing.InOutSine
                    }
                }

                // Flickers a little.
                Item {
                    id: flicker

                    readonly property int halfTime: 900 + Math.random() * 400

                    opacity: 0.7 + Math.random() * 0.3

                    SequentialAnimation {
                        running: true
                        loops: Animation.Infinite

                        OpacityAnimator {
                            target: flicker
                            to: 0.7
                            duration: flicker.halfTime
                            easing.type: Easing.InOutSine
                        }

                        OpacityAnimator {
                            target: flicker
                            to: 1
                            duration: flicker.halfTime
                            easing.type: Easing.InOutSine
                        }
                    }

                    // The lantern and its halo, painted once per trip.
                    Canvas {
                        id: art

                        width: Math.ceil(lantern.size * 6.6)
                        height: width
                        x: -width / 2
                        y: -height / 2
                        onPaint: {
                            const ctx = getContext("2d");
                            const s = lantern.size;
                            const c = width / 2;
                            const alpha = 0.35 + lantern.depth * 0.65;
                            ctx.clearRect(0, 0, width, height);
                            const halo = ctx.createRadialGradient(c, c, 0, c, c, s * 3.2);
                            halo.addColorStop(0, root.rgba(root.glow, alpha * 0.45));
                            halo.addColorStop(1, root.rgba(root.glow, 0));
                            ctx.fillStyle = halo;
                            ctx.beginPath();
                            ctx.arc(c, c, s * 3.2, 0, Math.PI * 2);
                            ctx.fill();
                            // The paper body: a little wider at the top, a bright bottom.
                            ctx.fillStyle = root.rgba(root.paper, alpha);
                            ctx.beginPath();
                            ctx.moveTo(c - s * 0.55, c - s * 0.7);
                            ctx.lineTo(c + s * 0.55, c - s * 0.7);
                            ctx.lineTo(c + s * 0.42, c + s * 0.7);
                            ctx.lineTo(c - s * 0.42, c + s * 0.7);
                            ctx.closePath();
                            ctx.fill();
                            ctx.fillStyle = root.rgba(root.glow, alpha);
                            ctx.fillRect(c - s * 0.42, c + s * 0.5, s * 0.84, s * 0.2);
                        }
                    }
                }
            }
        }
    }

    // Dark hills along the bottom, in front of the lanterns. Painted once.
    Canvas {
        id: hillsLayer

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.height * 0.2
        z: 10
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = root.height;
            // Hill points are worked out for the whole screen, then moved up into this strip.
            const top = h - height;
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = root.rgba(root.hills, 1);
            ctx.beginPath();
            ctx.moveTo(0, height);
            for (let i = 0; i <= 20; i++) {
                const px = i / 20 * w;
                const py = h * (0.88 - 0.05 * Math.sin(i * 0.9) - 0.03 * Math.sin(i * 2.3)) - top;
                ctx.lineTo(px, py);
            }
            ctx.lineTo(w, height);
            ctx.closePath();
            ctx.fill();
        }
    }
}
