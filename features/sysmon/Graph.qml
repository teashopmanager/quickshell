/**
 * Graph.qml
 * ------------------------------------------------------------
 * A small line graph of the last values (0-100), used by the System
 * monitor for CPU, GPU and per-app history.
 *
 * HOW TO MODIFY:
 * - MORE LINES: add an entry to series (values and color).
 * - THICKER LINES: lineWidth.
 *
 * NOTE:
 * - Each series is an object with values (array, oldest first) and color.
 * - Values are 0-100 unless autoScale is on; then the top of the graph is
 *   the biggest value shown (for MB/s and the like).
 * - The newest value is at the right edge; length sets how many fit.
 * - Repaints whenever series changes.
 */

import "../../appearance" as Style
import QtQuick

Canvas {
    id: root

    // Lines to draw, each an object with values and color.
    property var series: []
    // How many values fit across the graph.
    property int length: 60
    property real lineWidth: 2
    // Faint area under the first line.
    property bool fill: true
    // true: the biggest value shown is the top, instead of 100.
    property bool autoScale: false
    readonly property real ceiling: {
        if (!root.autoScale)
            return 100;

        let biggest = 0;
        for (const line of root.series)
            for (const v of line.values || [])
                biggest = Math.max(biggest, v)

        return Math.max(1, biggest * 1.1);
    }

    onSeriesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        // Light guide lines at 25, 50 and 75 %.
        ctx.strokeStyle = Qt.rgba(Style.Theme.border.r, Style.Theme.border.g, Style.Theme.border.b, 0.5);
        ctx.lineWidth = 1;
        ctx.beginPath();
        for (const level of [0.25, 0.5, 0.75]) {
            const y = Math.round(height * level) + 0.5;
            ctx.moveTo(0, y);
            ctx.lineTo(width, y);
        }
        ctx.stroke();
        const step = width / Math.max(1, root.length - 1);
        const pad = root.lineWidth;
        root.series.forEach((line, index) => {
            const values = line.values || [];
            if (values.length < 2)
                return ;

            const start = root.length - values.length;
            const point = (i) => {
                const v = Math.max(0, Math.min(root.ceiling, values[i]));
                return [(start + i) * step, pad + (height - pad * 2) * (1 - v / root.ceiling)];
            };
            ctx.beginPath();
            for (let i = 0; i < values.length; i++) {
                const p = point(i);
                if (i === 0)
                    ctx.moveTo(p[0], p[1]);
                else
                    ctx.lineTo(p[0], p[1]);
            }
            const color = Qt.color(line.color);
            ctx.strokeStyle = color;
            ctx.lineWidth = root.lineWidth;
            ctx.lineJoin = "round";
            ctx.stroke();
            if (root.fill && index === 0) {
                ctx.lineTo(point(values.length - 1)[0], height);
                ctx.lineTo(point(0)[0], height);
                ctx.closePath();
                ctx.fillStyle = Qt.rgba(color.r, color.g, color.b, 0.12);
                ctx.fill();
            }
        });
    }
}
