/**
 * Rain.qml
 * ------------------------------------------------------------
 * Screensaver design: columns of falling characters in the accent color, in
 * the theme's font.
 *
 * HOW TO MODIFY:
 * - Change the characters in glyphs (keep to ones your font has).
 * - Change the size with fontSize and the speed with stepsPerSecond.
 * - Change the trail length with fade (lower = longer trails).
 */

import "../../../appearance" as Style
import QtQuick

Canvas {
    id: root

    property string glyphs: "01<>/\\{}[]()#$%&*+=-~:;?!ABCDEFXYZ"
    // Character height in px.
    property int fontSize: 18
    // How many rows each column falls per second.
    property real stepsPerSecond: 14
    // How much each step darkens what is already drawn (0..1).
    property real fade: 0.12
    // Row of the head of each column (negative = still above the screen).
    property var drops: []
    property bool cleared: false
    readonly property int columns: Math.ceil(width / (fontSize * 0.7))
    readonly property color headColor: Style.Theme.textPrimary
    readonly property color tailColor: Style.Theme.accent

    onColumnsChanged: {
        const list = [];
        for (let i = 0; i < root.columns; i++)
            list.push(-Math.random() * 40);
        root.drops = list;
    }

    Timer {
        interval: 2000 / root.stepsPerSecond
        running: root.visible
        repeat: true
        onTriggered: root.requestPaint()
    }

    onPaint: {
        const ctx = getContext("2d");
        if (!root.cleared) {
            ctx.fillStyle = "black";
            ctx.fillRect(0, 0, width, height);
            root.cleared = true;
        }
        // Darken the old characters a little, so they leave a trail.
        ctx.fillStyle = Qt.rgba(0, 0, 0, root.fade);
        ctx.fillRect(0, 0, width, height);
        ctx.font = root.fontSize + "px \"" + Style.Theme.fontFamily + "\"";
        const columnWidth = root.fontSize * 0.7;
        for (let i = 0; i < root.drops.length; i++) {
            const y = root.drops[i] * root.fontSize;
            if (y > 0) {
                ctx.fillStyle = Math.random() < 0.08 ? root.headColor : root.tailColor;
                ctx.fillText(root.glyphs.charAt(Math.floor(Math.random() * root.glyphs.length)), i * columnWidth, y);
            }
            root.drops[i] += 1;
            // Start the column over after it leaves the screen, at a random moment.
            if (y > height && Math.random() > 0.97)
                root.drops[i] = 0;
        }
    }
}
