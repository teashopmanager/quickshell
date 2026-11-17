/**
 * Starfield.qml
 * ------------------------------------------------------------
 * Screensaver design: stars flying toward you.
 *
 * HOW TO MODIFY:
 * - Change how many stars with count and how fast with speed.
 * - Change the colors in paintStars() (near stars use textPrimary,
 *   far ones the accent color).
 */

import "../../../appearance" as Style
import QtQuick

Canvas {
    id: root

    // Number of stars.
    property int count: 200
    // Depth per second a star travels (1 = from far away to you in 1 s).
    property real speed: 0.025
    // Stars: x, y in -1..1, z in 0..1 (0 = at the screen).
    property var stars: []
    readonly property color near: Style.Theme.textPrimary
    readonly property color far: Style.Theme.accent

    // A new star far away.
    function newStar(anywhere) {
        return {
            "x": Math.random() * 2 - 1,
            "y": Math.random() * 2 - 1,
            "z": anywhere ? Math.random() : 1
        };
    }

    Component.onCompleted: {
        const list = [];
        for (let i = 0; i < root.count; i++) list.push(root.newStar(true))
        root.stars = list;
    }
    onPaint: {
        const ctx = getContext("2d");
        ctx.fillStyle = "black";
        ctx.fillRect(0, 0, width, height);
        const cx = width / 2;
        const cy = height / 2;
        const spread = Math.max(width, height) * 0.5;
        for (const star of root.stars) {
            const px = cx + star.x / star.z * spread * 0.5;
            const py = cy + star.y / star.z * spread * 0.5;
            if (px < 0 || px > width || py < 0 || py > height)
                continue;

            const size = (1 - star.z) * 3 + 0.5;
            ctx.fillStyle = star.z < 0.35 ? root.near : root.far;
            ctx.fillRect(px, py, size, size);
        }
    }

    FrameAnimation {
        running: root.visible
        onTriggered: {
            const step = root.speed * frameTime;
            for (let i = 0; i < root.stars.length; i++) {
                root.stars[i].z -= step;
                if (root.stars[i].z <= 0.02)
                    root.stars[i] = root.newStar(false);

            }
            root.requestPaint();
        }
    }

}
