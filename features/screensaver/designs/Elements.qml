/**
 * Elements.qml
 * ------------------------------------------------------------
 * Screensaver design: the four elements take turns on the screen, each for a
 * while, fading into the next:
 *   water  slow waves rolling across
 *   earth  stone pillars rising from the ground, pebbles floating up
 *   fire   embers rising from a glow, cooling from yellow to red
 *   air    pale streaks swirling around in the wind
 *
 * HOW TO MODIFY:
 * - HOW LONG EACH ELEMENT STAYS: sceneTime; the fade between them: fadeTime (s).
 * - THE ORDER, OR LEAVE ONE OUT: order.
 * - THE COLORS: palettes below (background, then the element's colors).
 * - SMOOTHER OR LIGHTER ON THE COMPUTER: fps.
 *
 * NOTE:
 * - Each element keeps its own particles, so it carries on where it was.
 */

import QtQuick

Canvas {
    id: root

    property real sceneTime: 4
    property real fadeTime: 2
    property var order: ["water", "earth", "fire", "air"]
    property int fps: 30
    property var palettes: ({
        "water": ["#04182c", "#185fa5", "#378add", "#85b7eb"],
        "earth": ["#0e1608", "#27500a", "#3b6d11", "#8a6a4a"],
        "fire": ["#120604", "#fac775", "#ef9f27", "#d85a30"],
        "air": ["#dcd6c8", "#b4b2a9", "#888780", "#f1efe8"]
    })
    property real t: 0
    property real sinceFrame: 0
    property var embers: []
    property var pebbles: []
    property var gusts: []

    function hex(c, alpha) {
        const n = parseInt(c.slice(1), 16);
        return "rgba(" + ((n >> 16) & 255) + "," + ((n >> 8) & 255) + "," + (n & 255) + "," + alpha.toFixed(3) + ")";
    }

    function newEmber() {
        return {
            "x": 0.1 + Math.random() * 0.8,
            "y": 1 + Math.random() * 0.05,
            "life": 0,
            "span": 4 + Math.random() * 5,
            "size": 1 + Math.random() * 2.5,
            "phase": Math.random() * 6.3
        };
    }

    function newPebble() {
        return {
            "x": Math.random(),
            "y": 0.85 + Math.random() * 0.15,
            "size": 2 + Math.random() * 6,
            "speed": 0.01 + Math.random() * 0.02
        };
    }

    function newGust() {
        return {
            "angle": Math.random() * 6.3,
            "radius": 0.1 + Math.random() * 0.45,
            "speed": 0.15 + Math.random() * 0.35,
            "length": 0.2 + Math.random() * 0.6,
            "cx": 0.3 + Math.random() * 0.4,
            "cy": 0.3 + Math.random() * 0.4
        };
    }

    // The element shown now and how far the fade into the next one has come (0-1).
    function scene() {
        const cycle = root.sceneTime * root.order.length;
        const at = root.t % cycle;
        const index = Math.floor(at / root.sceneTime);
        const into = at - index * root.sceneTime;
        const fade = into > root.sceneTime - root.fadeTime ? (into - (root.sceneTime - root.fadeTime)) / root.fadeTime : 0;
        return {
            "now": root.order[index],
            "next": root.order[(index + 1) % root.order.length],
            "fade": fade
        };
    }

    function drawWater(ctx, w, h, alpha) {
        const p = root.palettes.water;
        ctx.fillStyle = root.hex(p[0], alpha);
        ctx.fillRect(0, 0, w, h);
        for (let layer = 0; layer < 6; layer++) {
            const base = h * (0.35 + layer * 0.1);
            const amplitude = h * (0.015 + layer * 0.006);
            const length = w * (0.35 + layer * 0.08);
            const shift = root.t * (0.05 + layer * 0.02) * w;
            ctx.strokeStyle = root.hex(p[1 + layer % 3], alpha * (0.25 + layer * 0.1));
            ctx.lineWidth = 1.5 + layer * 0.6;
            ctx.beginPath();
            for (let x = 0; x <= w; x += 12) {
                const y = base + Math.sin((x + shift) / length * Math.PI * 2) * amplitude + Math.sin((x - shift * 0.6) / (length * 0.45) * Math.PI * 2) * amplitude * 0.35;
                if (x === 0)
                    ctx.moveTo(x, y);
                else
                    ctx.lineTo(x, y);
            }
            ctx.stroke();
        }
    }

    function drawEarth(ctx, w, h, alpha) {
        const p = root.palettes.earth;
        ctx.fillStyle = root.hex(p[0], alpha);
        ctx.fillRect(0, 0, w, h);
        // Pillars that rise and settle slowly, each at its own pace.
        const pillars = 9;
        for (let i = 0; i < pillars; i++) {
            const width = w / pillars * 0.62;
            const x = (i + 0.19) * w / pillars;
            const rise = 0.5 + 0.5 * Math.sin(root.t * (0.08 + i * 0.013) + i * 1.9);
            const height = h * (0.12 + rise * 0.38 + (i % 3) * 0.05);
            ctx.fillStyle = root.hex(i % 2 === 0 ? p[1] : p[2], alpha * 0.9);
            ctx.fillRect(x, h - height, width, height);
            ctx.fillStyle = root.hex(p[3], alpha * 0.5);
            ctx.fillRect(x, h - height, width, Math.max(3, h * 0.008));
        }
        for (const pebble of root.pebbles) {
            ctx.fillStyle = root.hex(p[3], alpha * 0.8);
            ctx.fillRect(pebble.x * w, pebble.y * h, pebble.size, pebble.size);
        }
    }

    function drawFire(ctx, w, h, alpha) {
        const p = root.palettes.fire;
        ctx.fillStyle = root.hex(p[0], alpha);
        ctx.fillRect(0, 0, w, h);
        const glow = ctx.createLinearGradient(0, h, 0, h * 0.6);
        glow.addColorStop(0, root.hex(p[3], alpha * 0.45));
        glow.addColorStop(1, root.hex(p[3], 0));
        ctx.fillStyle = glow;
        ctx.fillRect(0, h * 0.6, w, h * 0.4);
        for (const ember of root.embers) {
            const age = ember.life / ember.span;
            // Yellow when young, orange, then red as it cools.
            const color = age < 0.33 ? p[1] : age < 0.66 ? p[2] : p[3];
            ctx.fillStyle = root.hex(color, alpha * (1 - age) * 0.95);
            ctx.beginPath();
            ctx.arc(ember.x * w, ember.y * h, ember.size * (1 - age * 0.5), 0, Math.PI * 2);
            ctx.fill();
        }
    }

    function drawAir(ctx, w, h, alpha) {
        const p = root.palettes.air;
        ctx.fillStyle = root.hex(p[0], alpha);
        ctx.fillRect(0, 0, w, h);
        const unit = Math.min(w, h);
        ctx.lineCap = "round";
        for (let i = 0; i < root.gusts.length; i++) {
            const gust = root.gusts[i];
            ctx.strokeStyle = root.hex(p[1 + i % 3], alpha * 0.7);
            ctx.lineWidth = 1.5 + (i % 3);
            ctx.beginPath();
            ctx.arc(gust.cx * w, gust.cy * h, gust.radius * unit, gust.angle, gust.angle + gust.length);
            ctx.stroke();
        }
    }

    function draw(ctx, name, w, h, alpha) {
        if (alpha <= 0)
            return ;

        if (name === "water")
            root.drawWater(ctx, w, h, alpha);
        else if (name === "earth")
            root.drawEarth(ctx, w, h, alpha);
        else if (name === "fire")
            root.drawFire(ctx, w, h, alpha);
        else
            root.drawAir(ctx, w, h, alpha);
    }

    Component.onCompleted: {
        const embers = [];
        for (let i = 0; i < 160; i++) {
            const ember = root.newEmber();
            ember.y = Math.random();
            ember.life = Math.random() * ember.span;
            embers.push(ember);
        }
        root.embers = embers;
        const pebbles = [];
        for (let i = 0; i < 40; i++) {
            const pebble = root.newPebble();
            pebble.y = Math.random();
            pebbles.push(pebble);
        }
        root.pebbles = pebbles;
        const gusts = [];
        for (let i = 0; i < 28; i++) gusts.push(root.newGust())
        root.gusts = gusts;
    }
    onPaint: {
        const ctx = getContext("2d");
        const now = root.scene();
        ctx.globalCompositeOperation = "source-over";
        root.draw(ctx, now.now, width, height, 1);
        if (now.fade > 0)
            root.draw(ctx, now.next, width, height, now.fade);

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
            for (let i = 0; i < root.embers.length; i++) {
                const ember = root.embers[i];
                ember.life += step;
                ember.y -= step * 0.06;
                ember.x += Math.sin(root.t * 1.4 + ember.phase) * step * 0.01;
                if (ember.life > ember.span || ember.y < -0.05)
                    root.embers[i] = root.newEmber();

            }
            for (let i = 0; i < root.pebbles.length; i++) {
                const pebble = root.pebbles[i];
                pebble.y -= pebble.speed * step;
                if (pebble.y < -0.05)
                    root.pebbles[i] = root.newPebble();

            }
            for (const gust of root.gusts) gust.angle += gust.speed * step
            root.requestPaint();
        }
    }

}
