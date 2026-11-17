/**
 * Logo.qml
 * ------------------------------------------------------------
 * Screensaver design: a logo that bounces off the screen edges and changes
 * color every time it hits one.
 *
 * HOW TO MODIFY:
 * - Change the logo with "screensaver": { "logo": "/path/to/file.svg" }
 *   in state/appearance.json (default assets/icons/arch-linux.svg).
 * - Change the size with logoSize (part of the screen height) and the
 *   speed with speed (px per second).
 * - Change the colors in colorNames (theme color names, see Theme.named()).
 *
 * NOTE:
 * - The logo is painted on a Canvas in one color (its shape is kept,
 *   its own colors are replaced), so any SVG or PNG works.
 */

import "../../../appearance" as Style
import QtQuick

Item {
    id: root

    property real logoSize: 0.16
    property real speed: 160
    property var colorNames: ["blue", "magenta", "cyan", "green", "yellow", "red"]
    property int colorIndex: 0
    property real vx: root.speed * 0.8
    property real vy: root.speed * 0.6
    readonly property string logoPath: Style.Appearance.data?.screensaver?.logo ?? ""

    Rectangle {
        anchors.fill: parent
        color: "black"
    }

    // The logo, painted in the current color: the image is drawn, then
    // the color is filled only where the image has pixels (source-in).
    Canvas {
        id: logo

        readonly property string source: root.logoPath !== "" ? "file://" + root.logoPath : Qt.resolvedUrl("../../../assets/icons/arch-linux.svg")
        readonly property color tint: Style.Theme.named(root.colorNames[root.colorIndex % root.colorNames.length])

        // Starts somewhere random, inside the screen.
        x: Math.random() * Math.max(1, root.width - width)
        y: Math.random() * Math.max(1, root.height - height)
        width: root.height * root.logoSize
        height: width
        onSourceChanged: loadImage(source)
        onImageLoaded: requestPaint()
        onTintChanged: requestPaint()
        onWidthChanged: requestPaint()
        Component.onCompleted: loadImage(source)
        onPaint: {
            const ctx = getContext("2d");
            ctx.globalCompositeOperation = "source-over";
            ctx.clearRect(0, 0, width, height);
            if (!isImageLoaded(source))
                return ;

            ctx.drawImage(source, 0, 0, width, height);
            ctx.globalCompositeOperation = "source-in";
            ctx.fillStyle = tint;
            ctx.fillRect(0, 0, width, height);
        }
    }

    function bounce() {
        root.colorIndex += 1;
    }

    FrameAnimation {
        running: root.visible
        onTriggered: {
            let x = logo.x + root.vx * frameTime;
            let y = logo.y + root.vy * frameTime;
            if (x < 0 || x + logo.width > root.width) {
                root.vx = -root.vx;
                x = Math.max(0, Math.min(x, root.width - logo.width));
                root.bounce();
            }
            if (y < 0 || y + logo.height > root.height) {
                root.vy = -root.vy;
                y = Math.max(0, Math.min(y, root.height - logo.height));
                root.bounce();
            }
            logo.x = x;
            logo.y = y;
        }
    }
}
