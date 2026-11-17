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
 * - SMOOTHER OR LIGHTER ON THE COMPUTER: fps.
 */

import "../../../appearance" as Style
import QtQuick

Canvas {
    id: root

    property int count: 46
    property real speed: 0.55
    property int fps: 30
    property bool useAccent: false
    readonly property color glow: root.useAccent ? Style.Theme.accent : "#ef9f27"
    property color paper: "#fac775"
    property color sky: "#0b0f22"
    property color hills: "#05070f"
    property var lanterns: []
    property var stars: []
    property real t: 0
    property real sinceFrame: 0

    // A lantern below the screen (or anywhere, at the start).
    function newLantern(anywhere) {
        const depth = Math.random();
        return {
            "x": Math.random(),
            "y": anywhere ? Math.random() * 1.1 : 1.05 + Math.random() * 0.3,
            "depth": depth,
            "phase": Math.random() * Math.PI * 2,
            "flicker": Math.random() * Math.PI * 2
        };
    }

    function rgba(c, alpha) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + alpha.toFixed(3) + ")";
    }

    Component.onCompleted: {
        const list = [];
        for (let i = 0; i < root.count; i++)
            list.push(root.newLantern(true));
        root.lanterns = list.sort((a, b) => {
            return a.depth - b.depth;
        });
        const sky = [];
        for (let i = 0; i < 120; i++)
            sky.push({
            "x": Math.random(),
            "y": Math.random() * 0.75,
            "size": Math.random() < 0.9 ? 1 : 2
        });
        root.stars = sky;
    }

    FrameAnimation {
        running: root.visible
        onTriggered: {
            root.t += frameTime;
            root.sinceFrame += frameTime;
            if (root.sinceFrame < 1 / root.fps)
                return ;

            const step = root.sinceFrame;
            root.sinceFrame = 0;
            for (let i = 0; i < root.lanterns.length; i++) {
                const lantern = root.lanterns[i];
                // Near lanterns rise faster; all of them sway a little.
                lantern.y -= (0.3 + lantern.depth * 0.7) * root.speed / 60 * step;
                lantern.x += Math.sin(root.t * 0.25 + lantern.phase) * 0.0004;
                if (lantern.y < -0.1)
                    root.lanterns[i] = root.newLantern(false);

            }
            root.requestPaint();
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        const w = width;
        const h = height;
        ctx.fillStyle = root.rgba(root.sky, 1);
        ctx.fillRect(0, 0, w, h);
        for (const star of root.stars) {
            ctx.fillStyle = "rgba(255,255,255," + (0.25 + 0.2 * Math.sin(root.t + star.x * 40)).toFixed(3) + ")";
            ctx.fillRect(star.x * w, star.y * h, star.size, star.size);
        }
        // Lanterns, far ones first; they fade as they get high up.
        const unit = Math.min(w, h);
        for (const lantern of root.lanterns) {
            const size = unit * (0.008 + lantern.depth * 0.028);
            const x = lantern.x * w;
            const y = lantern.y * h;
            const height01 = Math.max(0, Math.min(1, lantern.y));
            const flicker = 0.85 + 0.15 * Math.sin(root.t * 3 + lantern.flicker);
            const alpha = (0.35 + lantern.depth * 0.65) * (0.25 + 0.75 * height01) * flicker;
            const halo = ctx.createRadialGradient(x, y, 0, x, y, size * 3.2);
            halo.addColorStop(0, root.rgba(root.glow, alpha * 0.45));
            halo.addColorStop(1, root.rgba(root.glow, 0));
            ctx.fillStyle = halo;
            ctx.beginPath();
            ctx.arc(x, y, size * 3.2, 0, Math.PI * 2);
            ctx.fill();
            // The paper body: a little wider at the top, a bright bottom.
            ctx.fillStyle = root.rgba(root.paper, alpha);
            ctx.beginPath();
            ctx.moveTo(x - size * 0.55, y - size * 0.7);
            ctx.lineTo(x + size * 0.55, y - size * 0.7);
            ctx.lineTo(x + size * 0.42, y + size * 0.7);
            ctx.lineTo(x - size * 0.42, y + size * 0.7);
            ctx.closePath();
            ctx.fill();
            ctx.fillStyle = root.rgba(root.glow, alpha);
            ctx.fillRect(x - size * 0.42, y + size * 0.5, size * 0.84, size * 0.2);
        }
        // Dark hills along the bottom.
        ctx.fillStyle = root.rgba(root.hills, 1);
        ctx.beginPath();
        ctx.moveTo(0, h);
        for (let i = 0; i <= 20; i++) {
            const px = i / 20 * w;
            const py = h * (0.88 - 0.05 * Math.sin(i * 0.9) - 0.03 * Math.sin(i * 2.3));
            ctx.lineTo(px, py);
        }
        ctx.lineTo(w, h);
        ctx.closePath();
        ctx.fill();
    }
}
