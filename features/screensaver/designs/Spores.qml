/**
 * Spores.qml
 * ------------------------------------------------------------
 * Screensaver design: a dark, quiet room where shafts of sunlight fall in at
 * a slant through a broken roof. Dust and spores float slowly through the air
 * and light up as they drift through the beams.
 *
 * HOW TO MODIFY:
 * - MORE OR FEWER SPORES: count.
 * - HOW FAST THEY DRIFT: drift.
 * - THE BEAMS: beams below (where along the top, how wide); slope sets the angle.
 * - THE COLORS: light (beams and lit spores) and room (the dark background).
 * - SMOOTHER OR LIGHTER ON THE COMPUTER: fps.
 */

import QtQuick

Canvas {
    id: root

    property int count: 260
    property real drift: 0.012
    property real slope: 0.38
    property int fps: 30
    property color light: "#f1e2b8"
    property color room: "#100e0b"
    // Each beam: where it starts along the top (0-1 of the width) and its width (0-1).
    property var beams: [{
        "start": 0.28,
        "width": 0.13
    }, {
        "start": 0.47,
        "width": 0.07
    }, {
        "start": 0.6,
        "width": 0.1
    }]
    property var spores: []
    property real t: 0
    property real sinceFrame: 0

    // A spore somewhere in the room.
    function newSpore() {
        return {
            "x": Math.random(),
            "y": Math.random(),
            "vx": (Math.random() - 0.5) * root.drift,
            "vy": (Math.random() - 0.4) * root.drift,
            "size": 0.6 + Math.random() * 2.2,
            "phase": Math.random() * Math.PI * 2
        };
    }

    // How much a point (0-1 coordinates) is inside a beam: 0 outside, 1 in the middle.
    function beamLight(x, y) {
        let best = 0;
        const aspect = root.height / Math.max(1, root.width);
        for (const beam of root.beams) {
            const center = beam.start + beam.width / 2 + y * root.slope * aspect;
            const distance = Math.abs(x - center) / (beam.width / 2);
            if (distance < 1)
                best = Math.max(best, 1 - distance * distance);

        }
        return best;
    }

    function rgba(c, alpha) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + alpha.toFixed(3) + ")";
    }

    Component.onCompleted: {
        const list = [];
        for (let i = 0; i < root.count; i++)
            list.push(root.newSpore());
        root.spores = list;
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
            for (const spore of root.spores) {
                // A slow random walk, with a little sway.
                spore.vx += (Math.random() - 0.5) * root.drift * 0.08;
                spore.vy += (Math.random() - 0.5) * root.drift * 0.08;
                spore.vx = Math.max(-root.drift, Math.min(root.drift, spore.vx));
                spore.vy = Math.max(-root.drift, Math.min(root.drift, spore.vy));
                spore.x += (spore.vx + Math.sin(root.t * 0.3 + spore.phase) * root.drift * 0.3) * step;
                spore.y += spore.vy * step;
                if (spore.x < -0.02)
                    spore.x = 1.02;

                if (spore.x > 1.02)
                    spore.x = -0.02;

                if (spore.y < -0.02)
                    spore.y = 1.02;

                if (spore.y > 1.02)
                    spore.y = -0.02;

            }
            root.requestPaint();
        }
    }

    onPaint: {
        const ctx = getContext("2d");
        const w = width;
        const h = height;
        ctx.fillStyle = root.rgba(root.room, 1);
        ctx.fillRect(0, 0, w, h);
        // The beams, breathing slowly as if clouds pass outside.
        for (let i = 0; i < root.beams.length; i++) {
            const beam = root.beams[i];
            const strength = 0.07 + 0.03 * Math.sin(root.t * 0.15 + i * 1.7);
            const left = beam.start * w;
            const right = (beam.start + beam.width) * w;
            const shift = h * root.slope;
            const gradient = ctx.createLinearGradient(0, 0, 0, h);
            gradient.addColorStop(0, root.rgba(root.light, strength * 1.6));
            gradient.addColorStop(1, root.rgba(root.light, strength * 0.3));
            ctx.fillStyle = gradient;
            ctx.beginPath();
            ctx.moveTo(left, 0);
            ctx.lineTo(right, 0);
            ctx.lineTo(right + shift, h);
            ctx.lineTo(left + shift, h);
            ctx.closePath();
            ctx.fill();
        }
        // The spores: faint in the dark, bright in a beam.
        for (const spore of root.spores) {
            const lit = root.beamLight(spore.x, spore.y);
            const twinkle = 0.75 + 0.25 * Math.sin(root.t * 1.3 + spore.phase);
            const alpha = (0.06 + lit * 0.85) * twinkle;
            const size = spore.size * (1 + lit * 0.6);
            ctx.fillStyle = root.rgba(root.light, alpha);
            ctx.beginPath();
            ctx.arc(spore.x * w, spore.y * h, size, 0, Math.PI * 2);
            ctx.fill();
        }
    }
}
