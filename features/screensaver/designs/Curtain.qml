/**
 * Curtain.qml
 * ------------------------------------------------------------
 * Screensaver design: an abandoned room in front of an overgrown window.
 * Lace curtains move in the breeze, ivy grows in through broken panes, and
 * dust floats in the light. The sky outside follows the real time of day:
 * night with stars and a moon, sunrise, daylight and sunset.
 *
 * HOW TO MODIFY:
 * - TEST A TIME OF DAY: forceHour (e.g. 6.5, 12, 16.5, 23). -1 = real time.
 * - WHERE YOU LIVE (sunrise and sunset times): latitude, longitude.
 * - HOW STRONG THE BREEZE IS: breeze.
 * - MORE OR LESS DUST: dustCount.
 * - THE SKY COLORS: the stops in skyStops (k = how high the sun is).
 * - SMOOTHER OR LIGHTER ON THE COMPUTER: fps.
 *
 * NOTE:
 * - The heavy parts (room, window, ivy, curtains, light) are painted once a
 *   minute; only the dust is painted every frame. The curtains move as
 *   whole pictures, which costs almost nothing.
 * - Randomness uses a fixed seed, so the picture stays the same when it is
 *   repainted each minute.
 * - The whole scene drifts a few pixels very slowly so nothing burns in.
 */

import QtQuick

Item {
    id: root

    // Hour to show (0-24) for testing, -1 = the real time.
    property real forceHour: -1
    // Stockholm by default.
    property real latitude: 59.33
    property real longitude: 18.07
    property real breeze: 1
    property int dustCount: 160
    property int fps: 30
    // Change to get another arrangement of ivy, cracks and dust.
    property int seed: 7
    // false = hold still (the live wallpaper sets this while windows cover it).
    property bool running: true
    // Film grain over everything (0 = off).
    property real grain: 0.035

    // Sky colors by k: -1 = deep night, 0 = the sun on the horizon,
    // 1 = the sun as high as it gets today. "dawn" is used instead of
    // "bottom" in the morning.
    property var skyStops: [
        { "k": -1.0, "top": "#03050b", "bottom": "#0a1020", "light": "#6f86bb", "amount": 0.16, "ambient": 0.30 },
        { "k": -0.5, "top": "#0f1530", "bottom": "#352d4e", "light": "#9a8cbc", "amount": 0.20, "ambient": 0.36 },
        { "k": -0.12, "top": "#262852", "bottom": "#b8573a", "dawn": "#c98793", "light": "#ff9258", "amount": 0.45, "ambient": 0.44 },
        { "k": 0.0, "top": "#454a7c", "bottom": "#f38a45", "dawn": "#f4a98a", "light": "#ffa860", "amount": 0.72, "ambient": 0.52 },
        { "k": 0.25, "top": "#7891c0", "bottom": "#ffd498", "dawn": "#ffd8b0", "light": "#ffcf88", "amount": 0.86, "ambient": 0.6 },
        { "k": 0.6, "top": "#7cacdf", "bottom": "#e4edf0", "light": "#fff1d8", "amount": 0.82, "ambient": 0.66 },
        { "k": 1.0, "top": "#679fdb", "bottom": "#dfeaf1", "light": "#ffffff", "amount": 0.8, "ambient": 0.68 }
    ]

    // The current light, see updateSky().
    property var sky: ({})
    property real t: 0
    property real sinceFrame: 0
    // 0..1, how hard the wind blows right now.
    readonly property real gust: (0.5 + 0.5 * Math.sin(t * 0.23)) * (0.65 + 0.35 * Math.sin(t * 0.61 + 1.3))
    property var dust: []

    // ---- small helpers --------------------------------------------------

    function rand(seed) {
        let a = seed >>> 0;
        return function() {
            a = (a + 0x6D2B79F5) >>> 0;
            let x = Math.imul(a ^ (a >>> 15), 1 | a);
            x = (x + Math.imul(x ^ (x >>> 7), 61 | x)) ^ x;
            return ((x ^ (x >>> 14)) >>> 0) / 4294967296;
        };
    }

    function hex(s) {
        return [parseInt(s.substr(1, 2), 16), parseInt(s.substr(3, 2), 16), parseInt(s.substr(5, 2), 16)];
    }

    function mix(a, b, k) {
        return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k];
    }

    function css(c, alpha) {
        const f = (v) => Math.max(0, Math.min(255, Math.round(v)));
        return "rgba(" + f(c[0]) + "," + f(c[1]) + "," + f(c[2]) + "," + (alpha === undefined ? 1 : alpha).toFixed(3) + ")";
    }

    // A surface color as the room's light shows it. exposure: 0 = only the
    // dim room light, 1 = in the full light from the window.
    function lit(base, exposure) {
        const s = root.sky;
        const b = typeof base === "string" ? hex(base) : base;
        const out = [];
        for (let i = 0; i < 3; i++) {
            const ambient = s.ambient * (0.55 + 0.45 * s.top[i] / 255);
            const direct = s.amount * exposure * s.light[i] / 255;
            out.push(b[i] * (ambient * 0.55 + direct * 1.1));
        }
        return out;
    }

    // ---- the sun --------------------------------------------------------

    // Works out how high the sun is and picks the sky colors.
    function updateSky() {
        const rad = Math.PI / 180;
        const now = new Date();
        const startOfYear = new Date(now.getFullYear(), 0, 0);
        const day = Math.floor((now - startOfYear) / 86400000);
        const decl = 23.44 * rad * Math.sin(2 * Math.PI * (284 + day) / 365);
        const zone = -now.getTimezoneOffset() / 60;
        const clock = root.forceHour >= 0 ? root.forceHour : now.getHours() + now.getMinutes() / 60;
        const solar = clock + root.longitude / 15 - zone;
        const lat = root.latitude * rad;
        const hourAngle = 15 * (solar - 12) * rad;
        const altitude = Math.asin(Math.sin(lat) * Math.sin(decl) + Math.cos(lat) * Math.cos(decl) * Math.cos(hourAngle)) / rad;
        const highest = Math.max(4, 90 - Math.abs(root.latitude - decl / rad));
        const k = altitude < 0 ? Math.max(-1, altitude / 12) : Math.min(1, altitude / highest);
        const morning = solar < 12;
        // Find the two stops around k and blend them.
        const stops = root.skyStops;
        let lo = stops[0];
        let hi = stops[stops.length - 1];
        for (let i = 0; i < stops.length - 1; i++) {
            if (k >= stops[i].k && k <= stops[i + 1].k) {
                lo = stops[i];
                hi = stops[i + 1];
                break;
            }
        }
        const f = hi.k === lo.k ? 0 : (k - lo.k) / (hi.k - lo.k);
        const pick = (s) => hex(morning && s.dawn ? s.dawn : s.bottom);
        root.sky = {
            "k": k,
            "morning": morning,
            // 0 at sunrise .. 1 at sunset, used for the direction of the light.
            "progress": Math.max(0, Math.min(1, (solar - 6) / 12)),
            "top": mix(hex(lo.top), hex(hi.top), f),
            "bottom": mix(pick(lo), pick(hi), f),
            "light": mix(hex(lo.light), hex(hi.light), f),
            "amount": lo.amount + (hi.amount - lo.amount) * f,
            "ambient": lo.ambient + (hi.ambient - lo.ambient) * f,
            "night": Math.max(0, Math.min(1, -k * 2))
        };
        backdrop.requestPaint();
        beams.requestPaint();
        leftCurtain.requestPaint();
        rightCurtain.requestPaint();
        shade.requestPaint();
    }

    // ---- geometry (all layers share it) ----------------------------------

    function geo(w, h) {
        const g = {
            "x0": w * 0.5,
            "x1": w * 0.75,
            "top": -h * 0.05,
            "sill": h * 0.74,
            "frame": w * 0.012,
            "bar": w * 0.006,
            "reveal": w * 0.04,
            "cols": 3,
            "rows": 3
        };
        g.ix0 = g.x0 + g.frame;
        g.ix1 = g.x1 - g.frame;
        g.itop = g.top;
        g.ibot = g.sill - g.frame * 0.7;
        g.pane = function(c, r) {
            const pw = (g.ix1 - g.ix0 - g.bar * (g.cols - 1)) / g.cols;
            const ph = (g.ibot - g.itop - g.bar * (g.rows - 1)) / g.rows;
            return {
                "x": g.ix0 + c * (pw + g.bar),
                "y": g.itop + r * (ph + g.bar),
                "w": pw,
                "h": ph
            };
        };
        // Where the light goes: toward the right in the morning, the left in
        // the evening, steeper when the sun is high.
        const s = root.sky;
        const progress = s.k < 0 ? 0.75 : s.progress;
        g.dx = w * (0.22 - 0.62 * progress);
        g.dy = h * (0.75 + 0.35 * Math.max(0, s.k));
        return g;
    }

    // ---- painting --------------------------------------------------------

    function leafPath(ctx, len) {
        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.bezierCurveTo(-0.15 * len, 0.06 * len, -0.62 * len, -0.12 * len, -0.42 * len, -0.55 * len);
        ctx.quadraticCurveTo(-0.22 * len, -0.85 * len, 0, -len);
        ctx.quadraticCurveTo(0.22 * len, -0.85 * len, 0.42 * len, -0.55 * len);
        ctx.bezierCurveTo(0.62 * len, -0.12 * len, 0.15 * len, 0.06 * len, 0, 0);
        ctx.closePath();
    }

    // One pothos leaf at x, y. light: 0..1 how lit it is, back: behind glass.
    function drawLeaf(ctx, leaf, w) {
        const s = root.sky;
        const len = w * 0.03 * leaf.size;
        ctx.save();
        ctx.translate(leaf.x, leaf.y);
        ctx.rotate(leaf.angle);
        const green = hex(leaf.tone);
        // A soft shadow on whatever is behind the leaf gives it depth.
        if (!leaf.back) {
            ctx.save();
            ctx.translate(len * 0.1, len * 0.14);
            root.leafPath(ctx, len * 1.03);
            ctx.fillStyle = "rgba(0,0,0,0.3)";
            ctx.fill();
            ctx.restore();
        }
        // Leaves against the bright window glow through (backlit); leaves
        // deeper in the bunch get less light.
        const glow = leaf.backlit * s.amount * (1 - s.night) * leaf.depth;
        const dark = root.lit(green, leaf.light * leaf.depth);
        let bright = mix(dark, mix(hex("#9cc45a"), s.light, 0.3), glow * 0.5);
        // Warm, low light (sunrise, sunset) colors the leaves too.
        const warm = s.k > -0.2 ? Math.max(0, 0.45 - s.k) * 0.7 : 0;
        bright = mix(bright, mix(bright, s.light, 0.6), warm);
        const grad = ctx.createLinearGradient(-len * 0.5, 0, len * 0.5, -len);
        grad.addColorStop(0, root.css(mix(dark, [0, 0, 0], 0.35), 1));
        grad.addColorStop(0.55, root.css(bright, 1));
        grad.addColorStop(1, root.css(mix(bright, [255, 255, 230], 0.12 * glow), 1));
        root.leafPath(ctx, len);
        ctx.fillStyle = grad;
        ctx.fill();
        ctx.strokeStyle = root.css(mix(dark, [0, 0, 0], 0.5), 0.6);
        ctx.lineWidth = Math.max(0.6, len * 0.03);
        ctx.stroke();
        // The midrib and a few veins.
        ctx.strokeStyle = root.css(mix(bright, [255, 255, 220], 0.25), 0.45);
        ctx.lineWidth = Math.max(0.5, len * 0.025);
        ctx.beginPath();
        ctx.moveTo(0, -len * 0.02);
        ctx.quadraticCurveTo(len * 0.05, -len * 0.5, 0, -len * 0.92);
        for (let v = 1; v <= 3; v++) {
            const y = -len * (0.2 + v * 0.18);
            ctx.moveTo(0, y);
            ctx.quadraticCurveTo(-len * 0.15, y - len * 0.05, -len * 0.3, y - len * 0.14);
            ctx.moveTo(0, y);
            ctx.quadraticCurveTo(len * 0.15, y - len * 0.05, len * 0.3, y - len * 0.14);
        }
        ctx.stroke();
        ctx.restore();
    }

    // Every leaf, made once per size (fixed seed).
    function makeIvy(g, w, h) {
        const r = root.rand(root.seed * 97 + 3);
        const tones = ["#3f7a2a", "#4d8a2e", "#355f22", "#5c9a36", "#2e5a1f", "#4f8a3a"];
        const leaves = [];
        const stems = [];
        const addVine = (x, y, dirX, dirY, steps, size, inside) => {
            const stem = [[x, y]];
            for (let i = 0; i < steps; i++) {
                dirX += (r() - 0.5) * 0.5;
                const len = h * (0.026 + r() * 0.02);
                x += dirX * len;
                y += dirY * len;
                // Climbing vines stay inside the window.
                if (!inside && (x < g.ix0 + w * 0.01 || x > g.ix1 - w * 0.01)) {
                    x = Math.max(g.ix0 + w * 0.01, Math.min(g.ix1 - w * 0.01, x));
                    dirX = -dirX * 0.5;
                }
                stem.push([x, y]);
                const side = i % 2 === 0 ? 1 : -1;
                const inWindow = x > g.ix0 && x < g.ix1 && y < g.ibot;
                leaves.push({
                    "x": x + side * w * 0.006,
                    "y": y,
                    // Pothos leaves hang out sideways and droop.
                    "angle": side * (1.0 + r() * 0.9) + (r() - 0.5) * 0.3,
                    "size": size * (0.75 + r() * 0.5) * (1 - i / steps * 0.35),
                    // Now and then a leaf that is turning yellow or brown.
                    "tone": r() < 0.07 ? (r() < 0.5 ? "#9a8a3a" : "#7a5a2e") : tones[Math.floor(r() * tones.length)],
                    "depth": 0.55 + r() * 0.45,
                    "light": inWindow ? 0.4 : 0.85,
                    "backlit": inWindow ? 1 : 0.25,
                    "back": inside ? false : inWindow && r() < 0.55
                });
            }
            stems.push({ "points": stem, "back": !inside });
        };
        // Climbing up from the sill through the lower panes.
        // (most of them short, so the leaves gather low like real growth).
        for (let i = 0; i < 11; i++)
            addVine(g.ix0 + (g.ix1 - g.ix0) * (0.2 + r() * 0.8), g.ibot, (r() - 0.5) * 0.6, -1, 2 + Math.floor(r() * r() * 12), 1.2, false);
        // Hanging down the right side from the top.
        for (let i = 0; i < 4; i++)
            addVine(g.ix1 - (g.ix1 - g.ix0) * r() * 0.3, g.itop + h * r() * 0.1, (r() - 0.5) * 0.4, 1, 6 + Math.floor(r() * 6), 0.95, false);
        // Spilling over the sill into the room.
        for (let i = 0; i < 6; i++)
            addVine(g.ix0 + (g.ix1 - g.ix0) * (0.25 + r() * 0.75), g.sill + h * 0.01, -0.8 - r() * 0.5, 0.35, 3 + Math.floor(r() * 4), 1.15, true);
        return { "leaves": leaves, "stems": stems };
    }

    function drawStems(ctx, ivy, back) {
        for (const stem of ivy.stems) {
            if (stem.back !== back)
                continue;
            ctx.strokeStyle = root.css(root.lit("#4a5a2a", 0.6), 0.9);
            ctx.lineWidth = 1.6;
            ctx.beginPath();
            ctx.moveTo(stem.points[0][0], stem.points[0][1]);
            for (let i = 1; i < stem.points.length; i++)
                ctx.lineTo(stem.points[i][0], stem.points[i][1]);
            ctx.stroke();
        }
    }

    function paintBackdrop(ctx, w, h) {
        if (!root.sky.top)
            return ;

        const s = root.sky;
        const g = root.geo(w, h);
        const r = root.rand(root.seed * 31 + 1);
        // The wall: dark plaster, lit around the window.
        const wallBase = hex("#6b6255");
        ctx.fillStyle = root.css(root.lit(wallBase, 0.12));
        ctx.fillRect(0, 0, w, h);
        const spill = ctx.createRadialGradient((g.x0 + g.x1) / 2, g.sill * 0.6, 0, (g.x0 + g.x1) / 2, g.sill * 0.6, w * 0.55);
        spill.addColorStop(0, root.css(root.lit(wallBase, 0.55), 0.9));
        spill.addColorStop(1, root.css(root.lit(wallBase, 0.1), 0));
        ctx.fillStyle = spill;
        ctx.fillRect(0, 0, w, h);
        // Plaster texture: soft blotches, stains and peeling patches.
        for (let i = 0; i < 700; i++) {
            const x = r() * w;
            const y = r() * h;
            const size = w * (0.004 + r() * 0.03);
            ctx.fillStyle = r() < 0.5 ? "rgba(0,0,0," + (0.03 + r() * 0.06).toFixed(3) + ")" : root.css(root.lit(wallBase, 0.5), 0.03 + r() * 0.04);
            ctx.beginPath();
            ctx.arc(x, y, size, 0, Math.PI * 2);
            ctx.fill();
        }
        for (let i = 0; i < 14; i++) {
            // A peeled patch: lighter plaster with a dark rim.
            const cx = r() * w * 0.48;
            const cy = r() * h;
            const rad = w * (0.012 + r() * 0.035);
            ctx.beginPath();
            for (let a = 0; a <= 14; a++) {
                const ang = a / 14 * Math.PI * 2;
                const rr = rad * (0.6 + r() * 0.5);
                const px = cx + Math.cos(ang) * rr * 1.4;
                const py = cy + Math.sin(ang) * rr;
                if (a === 0)
                    ctx.moveTo(px, py);
                else
                    ctx.lineTo(px, py);
            }
            ctx.closePath();
            ctx.fillStyle = root.css(root.lit("#7d7466", 0.18), 0.55);
            ctx.fill();
            ctx.strokeStyle = "rgba(0,0,0,0.15)";
            ctx.lineWidth = 1;
            ctx.stroke();
        }
        // Water stains running down from the window.
        for (let i = 0; i < 10; i++) {
            const x = g.x0 - w * 0.02 + r() * (g.x1 - g.x0 + w * 0.06);
            const grad = ctx.createLinearGradient(0, g.sill, 0, g.sill + h * (0.1 + r() * 0.2));
            grad.addColorStop(0, "rgba(0,0,0,0.18)");
            grad.addColorStop(1, "rgba(0,0,0,0)");
            ctx.fillStyle = grad;
            ctx.fillRect(x, g.sill, w * (0.004 + r() * 0.01), h * 0.3);
        }
        // Soft shadows of the curtains on the wall beside the window.
        for (const band of [[g.x0 - w * 0.13, w * 0.07], [g.x1 + g.reveal, w * 0.07]]) {
            const shadow = ctx.createLinearGradient(band[0], 0, band[0] + band[1], 0);
            shadow.addColorStop(0, "rgba(0,0,0,0)");
            shadow.addColorStop(0.5, "rgba(0,0,0,0.22)");
            shadow.addColorStop(1, "rgba(0,0,0,0)");
            ctx.fillStyle = shadow;
            ctx.fillRect(band[0], 0, band[1], h * 0.95);
        }
        // The outside, seen through the opening.
        ctx.save();
        ctx.beginPath();
        ctx.rect(g.ix0, g.itop, g.ix1 - g.ix0, g.ibot - g.itop);
        ctx.clip();
        const skyGrad = ctx.createLinearGradient(0, g.itop, 0, g.ibot);
        skyGrad.addColorStop(0, root.css(s.top));
        skyGrad.addColorStop(0.75, root.css(mix(s.top, s.bottom, 0.8)));
        skyGrad.addColorStop(1, root.css(s.bottom));
        ctx.fillStyle = skyGrad;
        ctx.fillRect(g.ix0, g.itop, g.ix1 - g.ix0, g.ibot - g.itop);
        // Stars and a moon at night.
        if (s.night > 0.05) {
            const rs = root.rand(root.seed * 13 + 5);
            for (let i = 0; i < 70; i++) {
                const x = g.ix0 + rs() * (g.ix1 - g.ix0);
                const y = g.itop + rs() * (g.ibot - g.itop) * 0.7;
                ctx.fillStyle = "rgba(235,240,255," + (s.night * (0.3 + rs() * 0.7)).toFixed(3) + ")";
                ctx.fillRect(x, y, rs() < 0.15 ? 2 : 1.2, rs() < 0.15 ? 2 : 1.2);
            }
            const mx = g.ix0 + (g.ix1 - g.ix0) * 0.7;
            const my = g.itop + (g.ibot - g.itop) * 0.24;
            const mr = w * 0.011;
            const halo = ctx.createRadialGradient(mx, my, mr, mx, my, mr * 9);
            halo.addColorStop(0, "rgba(200,215,255," + (0.35 * s.night).toFixed(3) + ")");
            halo.addColorStop(1, "rgba(200,215,255,0)");
            ctx.fillStyle = halo;
            ctx.fillRect(mx - mr * 9, my - mr * 9, mr * 18, mr * 18);
            ctx.fillStyle = "rgba(236,238,228," + s.night.toFixed(3) + ")";
            ctx.beginPath();
            ctx.arc(mx, my, mr, 0, Math.PI * 2);
            ctx.fill();
        }
        // The sun, low in the window around sunrise and sunset.
        if (s.k > -0.15 && s.k < 0.4) {
            const height = Math.max(0, (s.k + 0.15) / 0.55);
            const sx = g.ix0 + (g.ix1 - g.ix0) * (s.morning ? 0.68 : 0.36);
            const sy = g.ibot - (g.ibot - g.itop) * (0.12 + height * 0.85);
            const strength = 1 - Math.abs(s.k - 0.1) / 0.5;
            const glow = ctx.createRadialGradient(sx, sy, 0, sx, sy, w * 0.16);
            glow.addColorStop(0, root.css(mix(s.light, [255, 255, 240], 0.6), 0.95 * strength));
            glow.addColorStop(0.08, root.css(s.light, 0.7 * strength));
            glow.addColorStop(0.35, root.css(s.light, 0.22 * strength));
            glow.addColorStop(1, root.css(s.light, 0));
            ctx.fillStyle = glow;
            ctx.fillRect(g.ix0, g.itop, g.ix1 - g.ix0, g.ibot - g.itop);
        }
        // Daylight haze: the top of the window is bright.
        if (s.k > 0.2) {
            const haze = ctx.createLinearGradient(0, g.itop, 0, g.ibot);
            haze.addColorStop(0, "rgba(255,255,250," + (0.35 * Math.min(1, s.k)).toFixed(3) + ")");
            haze.addColorStop(0.5, "rgba(255,255,250,0)");
            ctx.fillStyle = haze;
            ctx.fillRect(g.ix0, g.itop, g.ix1 - g.ix0, g.ibot - g.itop);
        }
        // Distant buildings in the haze, with some lit windows at night.
        const far = mix(s.bottom, s.top, 0.55);
        const building = mix(far, [20, 22, 30], 0.35 + 0.4 * s.night);
        const rb = root.rand(root.seed * 7 + 11);
        const blocks = [[0.02, 0.55, 0.2], [0.3, 0.66, 0.14], [0.55, 0.48, 0.18], [0.8, 0.62, 0.22]];
        for (const b of blocks) {
            const bx = g.ix0 + (g.ix1 - g.ix0) * b[0];
            const bw = (g.ix1 - g.ix0) * b[2];
            const by = g.itop + (g.ibot - g.itop) * b[1];
            ctx.fillStyle = root.css(mix(building, s.bottom, 0.45 * (1 - s.night)));
            ctx.fillRect(bx, by, bw, g.ibot - by);
            for (let wy = by + h * 0.015; wy < g.ibot - h * 0.03; wy += h * 0.022) {
                for (let wx = bx + bw * 0.12; wx < bx + bw * 0.85; wx += bw * 0.18) {
                    const on = rb() < 0.12 * s.night;
                    ctx.fillStyle = on ? "rgba(255,196,110,0.85)" : root.css(mix(building, [0, 0, 0], 0.25), 0.15 + 0.3 * s.night);
                    ctx.fillRect(wx, wy, bw * 0.07, h * 0.009);
                }
            }
        }
        // Treetops in front of the buildings.
        const treeColor = mix(root.lit("#2c4a20", 0.5), s.bottom, 0.25 + 0.15 * (1 - s.night));
        for (let i = 0; i < 26; i++) {
            const x = g.ix0 + rb() * (g.ix1 - g.ix0);
            const y = g.ibot - (g.ibot - g.itop) * (0.04 + rb() * 0.18);
            ctx.fillStyle = root.css(mix(treeColor, [0, 0, 0], rb() * 0.3));
            ctx.beginPath();
            ctx.arc(x, y, w * (0.012 + rb() * 0.02), 0, Math.PI * 2);
            ctx.fill();
        }
        ctx.fillStyle = root.css(mix(treeColor, [0, 0, 0], 0.2));
        ctx.fillRect(g.ix0, g.ibot - (g.ibot - g.itop) * 0.08, g.ix1 - g.ix0, h);
        // Mist close to the ground.
        const mist = ctx.createLinearGradient(0, g.ibot - (g.ibot - g.itop) * 0.35, 0, g.ibot);
        mist.addColorStop(0, root.css(s.bottom, 0));
        mist.addColorStop(1, root.css(s.bottom, 0.35 * (1 - s.night * 0.6)));
        ctx.fillStyle = mist;
        ctx.fillRect(g.ix0, g.itop, g.ix1 - g.ix0, g.ibot - g.itop);
        // Ivy growing outside the glass.
        const ivy = root.makeIvy(g, w, h);
        root.drawStems(ctx, ivy, true);
        for (const leaf of ivy.leaves)
            if (leaf.back)
                root.drawLeaf(ctx, leaf, w);
        // The glass: dirty, with a reflection; two panes are broken.
        const broken = { "1,0": true, "2,1": true };
        for (let c = 0; c < g.cols; c++) {
            for (let row = 0; row < g.rows; row++) {
                const p = g.pane(c, row);
                const dirt = ctx.createLinearGradient(p.x, p.y, p.x + p.w, p.y + p.h);
                dirt.addColorStop(0, "rgba(200,205,195,0.10)");
                dirt.addColorStop(0.5, "rgba(140,140,120,0.05)");
                dirt.addColorStop(1, "rgba(90,85,70,0.16)");
                ctx.fillStyle = dirt;
                if (broken[c + "," + row]) {
                    // Only jagged shards left along the edges.
                    ctx.beginPath();
                    ctx.moveTo(p.x, p.y);
                    ctx.lineTo(p.x + p.w, p.y);
                    ctx.lineTo(p.x + p.w, p.y + p.h * (0.15 + r() * 0.25));
                    ctx.lineTo(p.x + p.w * (0.55 + r() * 0.2), p.y + p.h * (0.1 + r() * 0.15));
                    ctx.lineTo(p.x + p.w * (0.3 + r() * 0.15), p.y + p.h * (0.3 + r() * 0.2));
                    ctx.lineTo(p.x + p.w * (0.1 + r() * 0.1), p.y + p.h * (0.15 + r() * 0.1));
                    ctx.lineTo(p.x + p.w * 0.06, p.y + p.h * (0.55 + r() * 0.3));
                    ctx.lineTo(p.x, p.y + p.h);
                    ctx.closePath();
                    ctx.fill();
                    ctx.strokeStyle = "rgba(230,235,230,0.35)";
                    ctx.lineWidth = 1;
                    ctx.stroke();
                } else {
                    ctx.fillRect(p.x, p.y, p.w, p.h);
                    // Specks of dirt and dried rain on the glass.
                    for (let i = 0; i < 18; i++) {
                        ctx.fillStyle = "rgba(60,55,45," + (0.08 + r() * 0.15).toFixed(3) + ")";
                        const sx = p.x + r() * p.w;
                        const sy = p.y + p.h * (0.4 + r() * 0.6);
                        ctx.fillRect(sx, sy, 1 + r() * 2, 1 + r() * 5);
                    }
                    // A soft diagonal reflection.
                    const shine = ctx.createLinearGradient(p.x, p.y, p.x + p.w, p.y + p.h);
                    shine.addColorStop(0.3, "rgba(255,255,255,0)");
                    shine.addColorStop(0.42, "rgba(255,255,255," + (0.07 + 0.05 * s.night).toFixed(3) + ")");
                    shine.addColorStop(0.5, "rgba(255,255,255,0)");
                    ctx.fillStyle = shine;
                    ctx.fillRect(p.x, p.y, p.w, p.h);
                }
            }
        }
        // Cracks in one pane.
        const crack = g.pane(0, 1);
        ctx.strokeStyle = "rgba(235,240,235,0.4)";
        ctx.lineWidth = 0.9;
        for (let i = 0; i < 6; i++) {
            let x = crack.x + crack.w * 0.55;
            let y = crack.y + crack.h * 0.4;
            const ang = i / 6 * Math.PI * 2 + r() * 0.5;
            ctx.beginPath();
            ctx.moveTo(x, y);
            for (let step = 0; step < 6; step++) {
                x += Math.cos(ang + (r() - 0.5) * 0.6) * crack.w * 0.09;
                y += Math.sin(ang + (r() - 0.5) * 0.6) * crack.w * 0.09;
                ctx.lineTo(x, y);
            }
            ctx.stroke();
        }
        ctx.restore();
        // The right side of the opening (the wall's thickness), lit.
        ctx.beginPath();
        ctx.moveTo(g.x1, g.top);
        ctx.lineTo(g.x1 + g.reveal, g.top - h * 0.03);
        ctx.lineTo(g.x1 + g.reveal, g.sill + h * 0.015);
        ctx.lineTo(g.x1, g.sill);
        ctx.closePath();
        const reveal = ctx.createLinearGradient(g.x1, 0, g.x1 + g.reveal, 0);
        reveal.addColorStop(0, root.css(root.lit("#9a9080", 0.9)));
        reveal.addColorStop(1, root.css(root.lit("#80786a", 0.45)));
        ctx.fillStyle = reveal;
        ctx.fill();
        // The frame and the bars: old paint, peeling.
        const paint = hex("#b9b2a2");
        const drawWood = (x, y, ww, hh, exposure) => {
            const grad = ctx.createLinearGradient(x, y, x + ww, y);
            grad.addColorStop(0, root.css(root.lit(paint, exposure * 0.55)));
            grad.addColorStop(0.5, root.css(root.lit(paint, exposure)));
            grad.addColorStop(1, root.css(root.lit(paint, exposure * 0.4)));
            ctx.fillStyle = grad;
            ctx.fillRect(x, y, ww, hh);
            // Flakes of bare, dark wood.
            const flakes = Math.floor((ww * hh) / (w * w * 0.0002)) + 2;
            for (let i = 0; i < flakes; i++) {
                ctx.fillStyle = root.css(root.lit("#4a3a28", exposure * 0.5), 0.5 + r() * 0.4);
                const fw = Math.min(ww, hh) * (0.2 + r() * 0.6);
                ctx.fillRect(x + r() * (ww - fw), y + r() * (hh - fw), fw * (0.4 + r()), fw * (0.3 + r() * 0.6));
            }
            ctx.strokeStyle = "rgba(0,0,0,0.45)";
            ctx.lineWidth = 1;
            ctx.strokeRect(x, y, ww, hh);
        };
        for (let c = 1; c < g.cols; c++) {
            const p = g.pane(c, 0);
            drawWood(p.x - g.bar, g.itop, g.bar, g.ibot - g.itop, 0.7);
        }
        for (let row = 1; row < g.rows; row++) {
            const p = g.pane(0, row);
            drawWood(g.ix0, p.y - g.bar, g.ix1 - g.ix0, g.bar, 0.75);
        }
        drawWood(g.x0, g.top, g.frame, g.sill - g.top, 0.45);
        drawWood(g.ix1, g.top, g.frame, g.sill - g.top, 0.9);
        drawWood(g.x0, g.ibot, g.x1 - g.x0, g.frame * 0.7, 0.8);
        // The sill: a lit top and a darker front edge.
        const sillTop = g.sill;
        const sillFront = g.sill + h * 0.022;
        ctx.beginPath();
        ctx.moveTo(g.x0 - w * 0.012, sillTop);
        ctx.lineTo(g.x1 + g.reveal, sillTop + h * 0.015);
        ctx.lineTo(g.x1 + g.reveal + w * 0.012, sillFront);
        ctx.lineTo(g.x0 - w * 0.03, sillFront);
        ctx.closePath();
        const sillGrad = ctx.createLinearGradient(g.x0, 0, g.x1, 0);
        sillGrad.addColorStop(0, root.css(root.lit("#a59d8c", 0.5)));
        sillGrad.addColorStop(1, root.css(root.lit("#a59d8c", 1)));
        ctx.fillStyle = sillGrad;
        ctx.fill();
        ctx.fillStyle = root.css(root.lit("#6e6658", 0.3));
        ctx.fillRect(g.x0 - w * 0.03, sillFront, g.x1 + g.reveal - g.x0 + w * 0.042, h * 0.03);
        const under = ctx.createLinearGradient(0, sillFront + h * 0.03, 0, sillFront + h * 0.09);
        under.addColorStop(0, "rgba(0,0,0,0.5)");
        under.addColorStop(1, "rgba(0,0,0,0)");
        ctx.fillStyle = under;
        ctx.fillRect(g.x0 - w * 0.03, sillFront + h * 0.03, g.x1 + g.reveal - g.x0 + w * 0.042, h * 0.06);
        // Ivy inside the room, over the frame and the sill.
        root.drawStems(ctx, ivy, false);
        for (const leaf of ivy.leaves)
            if (!leaf.back)
                root.drawLeaf(ctx, leaf, w);
    }

    // Shafts of light from each column of panes into the room.
    function paintBeams(ctx, w, h) {
        if (!root.sky.top)
            return ;

        const s = root.sky;
        const g = root.geo(w, h);
        const strength = s.amount * (s.k < 0 ? 0.5 : 1);
        for (let c = 0; c < g.cols; c++) {
            const p = g.pane(c, 0);
            // Many faint, slightly wider copies give soft edges.
            for (let pass = 0; pass < 7; pass++) {
                const grow = (pass - 2) * w * 0.005;
                const x0 = p.x - grow;
                const x1 = p.x + p.w + grow;
                const grad = ctx.createLinearGradient(p.x, g.itop + h * 0.2, p.x + g.dx, g.ibot + g.dy);
                grad.addColorStop(0, root.css(s.light, 0.045 * strength * (1 - pass / 8)));
                grad.addColorStop(0.6, root.css(s.light, 0.02 * strength * (1 - pass / 8)));
                grad.addColorStop(1, root.css(s.light, 0));
                ctx.fillStyle = grad;
                ctx.beginPath();
                ctx.moveTo(x0, g.itop + h * 0.15);
                ctx.lineTo(x1, g.itop + h * 0.15);
                ctx.lineTo(x1 + g.dx, g.ibot + g.dy);
                ctx.lineTo(x0 + g.dx, g.ibot + g.dy);
                ctx.closePath();
                ctx.fill();
            }
        }
        // Bloom: the bright window glows over the frame, the wall and the curtains.
        const cx = (g.ix0 + g.ix1) / 2;
        const cy = g.itop + (g.ibot - g.itop) * 0.55;
        const bloom = ctx.createRadialGradient(cx, cy, 0, cx, cy, w * 0.3);
        const bright = mix(s.light, s.bottom, 0.4);
        bloom.addColorStop(0, root.css(bright, 0.16 * strength * (1 - s.night * 0.6)));
        bloom.addColorStop(0.45, root.css(bright, 0.06 * strength * (1 - s.night * 0.6)));
        bloom.addColorStop(1, root.css(bright, 0));
        ctx.fillStyle = bloom;
        ctx.fillRect(0, 0, w, h);
        // Light lying on the sill.
        const pool = ctx.createRadialGradient(cx + g.dx * 0.05, g.sill + h * 0.01, 0, cx + g.dx * 0.05, g.sill + h * 0.01, (g.ix1 - g.ix0) * 0.6);
        pool.addColorStop(0, root.css(s.light, 0.25 * strength));
        pool.addColorStop(1, root.css(s.light, 0));
        ctx.fillStyle = pool;
        ctx.fillRect(g.x0 - w * 0.05, g.sill - h * 0.01, g.x1 - g.x0 + w * 0.12, h * 0.05);
    }

    // A lace curtain filling the canvas. side: -1 = left of the window, 1 = right.
    function paintCurtain(ctx, w, h, side, sw) {
        if (!root.sky.top)
            return ;

        const s = root.sky;
        const r = root.rand(root.seed * 17 + (side > 0 ? 2 : 1));
        ctx.clearRect(0, 0, w, h);
        // Light coming through the fabric is brighter on the window side.
        const base = mix(hex("#efe7d6"), s.light, 0.25);
        const lace = (exposure) => root.css(root.lit(base, exposure));
        // Folds: alternating light and shadow across the width.
        const grad = ctx.createLinearGradient(0, 0, w, 0);
        const folds = 30;
        for (let i = 0; i <= folds; i++) {
            const x = i / folds;
            const toWindow = side < 0 ? x : 1 - x;
            const wave = 0.5 + 0.5 * Math.sin(x * folds * 0.9 + r() * 0.8);
            const exposure = 0.25 + 0.8 * toWindow;
            grad.addColorStop(x, root.css(root.lit(base, exposure * (0.55 + 0.45 * wave)), 0.18 + 0.22 * wave));
        }
        ctx.fillStyle = grad;
        ctx.fillRect(0, 0, w, h);
        // Lace: small flowers in rows, and a fine mesh.
        const cell = sw * 0.018;
        for (let y = cell; y < h; y += cell * 1.6) {
            for (let x = (Math.round(y / cell) % 2) * cell * 0.8; x < w; x += cell * 1.6) {
                const toWindow = side < 0 ? x / w : 1 - x / w;
                ctx.strokeStyle = lace(0.4 + 0.7 * toWindow);
                ctx.globalAlpha = 0.18 + 0.12 * r();
                ctx.lineWidth = 1;
                ctx.beginPath();
                for (let petal = 0; petal < 5; petal++) {
                    const a = petal / 5 * Math.PI * 2;
                    const px = x + Math.cos(a) * cell * 0.28;
                    const py = y + Math.sin(a) * cell * 0.28;
                    ctx.moveTo(px + cell * 0.14, py);
                    ctx.arc(px, py, cell * 0.14, 0, Math.PI * 2);
                }
                ctx.stroke();
            }
        }
        ctx.globalAlpha = 0.07;
        ctx.strokeStyle = lace(0.7);
        ctx.beginPath();
        for (let d = -h; d < w + h; d += cell * 0.5) {
            ctx.moveTo(d, 0);
            ctx.lineTo(d + h, h);
            ctx.moveTo(d + h, 0);
            ctx.lineTo(d, h);
        }
        ctx.stroke();
        ctx.globalAlpha = 1;
        // Tears and a ragged hem: cut away.
        ctx.globalCompositeOperation = "destination-out";
        ctx.fillStyle = "rgba(0,0,0,1)";
        for (let i = 0; i < 5; i++) {
            const cx = r() * w;
            const cy = h * (0.35 + r() * 0.6);
            const rad = sw * (0.006 + r() * 0.012);
            ctx.beginPath();
            for (let a = 0; a <= 9; a++) {
                const ang = a / 9 * Math.PI * 2;
                const rr = rad * (0.5 + r() * 0.8);
                ctx.lineTo(cx + Math.cos(ang) * rr * 0.6, cy + Math.sin(ang) * rr * 1.6);
            }
            ctx.closePath();
            ctx.fill();
        }
        ctx.beginPath();
        ctx.moveTo(0, h);
        for (let x = 0; x <= w; x += w / 16)
            ctx.lineTo(x, h - h * (0.01 + r() * 0.06));
        ctx.lineTo(w, h);
        ctx.closePath();
        ctx.fill();
        // Fade to nothing at the top, where it disappears above the screen.
        ctx.globalCompositeOperation = "source-over";
    }

    // Darker corners and a darker left side.
    function paintShade(ctx, w, h) {
        if (!root.sky.top)
            return ;

        const s = root.sky;
        const g = root.geo(w, h);
        ctx.clearRect(0, 0, w, h);
        const left = ctx.createLinearGradient(0, 0, w * 0.55, 0);
        left.addColorStop(0, "rgba(0,0,0," + (0.6 + 0.2 * s.night).toFixed(3) + ")");
        left.addColorStop(1, "rgba(0,0,0,0)");
        ctx.fillStyle = left;
        ctx.fillRect(0, 0, w, h);
        const vignette = ctx.createRadialGradient((g.x0 + g.x1) / 2, h * 0.45, h * 0.3, (g.x0 + g.x1) / 2, h * 0.45, w * 0.75);
        vignette.addColorStop(0, "rgba(0,0,0,0)");
        vignette.addColorStop(1, "rgba(0,0,0,0.7)");
        ctx.fillStyle = vignette;
        ctx.fillRect(0, 0, w, h);
        // Film grain: a small noise tile repeated over the screen.
        if (root.grain > 0) {
            const size = 128;
            const tile = ctx.createImageData(size, size);
            const r = root.rand(root.seed * 3 + 21);
            for (let i = 0; i < size * size; i++) {
                const v = r() < 0.5 ? 0 : 255;
                tile.data[i * 4] = v;
                tile.data[i * 4 + 1] = v;
                tile.data[i * 4 + 2] = v;
                tile.data[i * 4 + 3] = Math.round(r() * 255 * root.grain);
            }
            ctx.fillStyle = ctx.createPattern(tile, "repeat");
            ctx.fillRect(0, 0, w, h);
        }
    }

    Component.onCompleted: {
        const r = root.rand(root.seed * 5 + 9);
        const motes = [];
        for (let i = 0; i < root.dustCount; i++)
            motes.push({
                "x": r(),
                "y": r(),
                "size": 0.5 + r() * 1.6,
                "phase": r() * 6.3,
                "speed": 0.002 + r() * 0.005
            });
        root.dust = motes;
        root.updateSky();
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.visible && root.running
        onTriggered: root.updateSky()
    }

    onForceHourChanged: updateSky()
    onWidthChanged: updateSky()
    onHeightChanged: updateSky()

    FrameAnimation {
        running: root.visible && root.running
        onTriggered: {
            root.t += frameTime;
            root.sinceFrame += frameTime;
            if (root.sinceFrame < 1 / root.fps)
                return ;

            const step = root.sinceFrame;
            root.sinceFrame = 0;
            for (const mote of root.dust) {
                mote.x += (Math.sin(root.t * 0.2 + mote.phase) * 0.5 + 0.2 * root.gust) * mote.speed * step;
                mote.y += (Math.cos(root.t * 0.15 + mote.phase) * 0.6 + 0.15) * mote.speed * step;
                if (mote.x > 1.02)
                    mote.x = -0.02;
                if (mote.x < -0.02)
                    mote.x = 1.02;
                if (mote.y > 1.02)
                    mote.y = -0.02;
                if (mote.y < -0.02)
                    mote.y = 1.02;
            }
            dustLayer.requestPaint();
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    // Everything drifts and breathes very slowly (no burn-in).
    Item {
        id: scene

        width: root.width
        height: root.height
        scale: 1.04
        x: Math.sin(root.t * 0.006) * root.width * 0.008
        y: Math.cos(root.t * 0.005) * root.height * 0.008

        Canvas {
            id: backdrop

            anchors.fill: parent
            onPaint: root.paintBackdrop(getContext("2d"), width, height)
        }

        Canvas {
            id: beams

            anchors.fill: parent
            // Clouds passing in front of the sun.
            opacity: 0.8 + 0.2 * Math.sin(root.t * 0.07) * Math.sin(root.t * 0.031 + 2)
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                root.paintBeams(ctx, width, height);
            }
        }

        Canvas {
            id: leftCurtain

            readonly property var g: root.geo(root.width, root.height)

            x: g.x0 - root.width * 0.085
            y: g.top - root.height * 0.03
            width: root.width * 0.16
            height: root.height * 0.98 - y
            onPaint: root.paintCurtain(getContext("2d"), width, height, -1, root.width)

            // The top hangs still; the bottom is blown into the room.
            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1 + 0.03 * root.gust * root.breeze, -(0.03 + 0.07 * root.gust) * root.breeze, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }
        }

        Canvas {
            id: rightCurtain

            readonly property var g: root.geo(root.width, root.height)

            x: g.x1 - root.width * 0.03
            y: g.top - root.height * 0.03
            width: root.width * 0.11
            height: root.height * 0.95 - y
            onPaint: root.paintCurtain(getContext("2d"), width, height, 1, root.width)

            transform: Matrix4x4 {
                matrix: Qt.matrix4x4(1, (0.015 + 0.035 * root.gust) * root.breeze, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
            }
        }

        // Dust: bright inside the light, almost invisible outside it.
        Canvas {
            id: dustLayer

            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                const s = root.sky;
                const g = root.geo(w, h);
                ctx.clearRect(0, 0, w, h);
                const cx = (g.ix0 + g.ix1) / 2;
                const half = (g.ix1 - g.ix0) / 2;
                for (const mote of root.dust) {
                    const px = mote.x * w;
                    const py = mote.y * h;
                    // How far along the light the mote is, and how far to the side.
                    const along = (py - g.itop) / (g.ibot + g.dy - g.itop);
                    const centre = cx + g.dx * Math.max(0, along);
                    const inBeam = along > 0.1 && along < 1 && Math.abs(px - centre) < half;
                    const twinkle = 0.65 + 0.35 * Math.sin(root.t * 1.3 + mote.phase);
                    const alpha = (inBeam ? 0.6 * s.amount * (1 - along * 0.6) : 0.05) * twinkle;
                    ctx.fillStyle = root.css(mix(s.light, [255, 255, 255], 0.4), alpha);
                    ctx.beginPath();
                    ctx.arc(px, py, mote.size, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
        }

        Canvas {
            id: shade

            anchors.fill: parent
            onPaint: root.paintShade(getContext("2d"), width, height)
        }
    }
}
