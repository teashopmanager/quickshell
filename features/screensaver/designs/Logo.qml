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
 *   its own colors are replaced), so any SVG or PNG works. It is only
 *   repainted when the color changes.
 * - Light on the computer: sideways and up/down are two Animators
 *   (render thread) running from edge to edge; JavaScript only runs at a
 *   bounce.
 */

import "../../../appearance" as Style
import QtQuick

Item {
    id: root

    property real logoSize: 0.16
    property real speed: 160
    property var colorNames: ["blue", "magenta", "cyan", "green", "yellow", "red"]
    property int colorIndex: 0
    // px per second sideways and up/down.
    readonly property real speedX: root.speed * 0.8
    readonly property real speedY: root.speed * 0.6
    property bool goingRight: Math.random() < 0.5
    property bool goingDown: Math.random() < 0.5
    property bool started: false
    readonly property string logoPath: Style.Appearance.data?.screensaver?.logo ?? ""

    function bounce() {
        root.colorIndex += 1;
    }

    // Moves sideways to the next edge.
    function runX() {
        const to = root.goingRight ? root.width - logo.width : 0;
        moveX.from = logo.x;
        moveX.to = to;
        moveX.duration = Math.max(1, Math.abs(to - logo.x) / root.speedX * 1000);
        moveX.start();
    }

    // Moves up or down to the next edge.
    function runY() {
        const to = root.goingDown ? root.height - logo.height : 0;
        moveY.from = logo.y;
        moveY.to = to;
        moveY.duration = Math.max(1, Math.abs(to - logo.y) / root.speedY * 1000);
        moveY.start();
    }

    // Starts once the real size is known.
    function begin() {
        if (root.started || root.width <= 0 || root.height <= 0)
            return ;

        root.started = true;
        logo.x = Math.random() * Math.max(1, root.width - logo.width);
        logo.y = Math.random() * Math.max(1, root.height - logo.height);
        root.runX();
        root.runY();
    }

    Component.onCompleted: begin()
    onWidthChanged: begin()
    onHeightChanged: begin()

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

    XAnimator {
        id: moveX

        target: logo
        onFinished: {
            root.goingRight = !root.goingRight;
            root.bounce();
            root.runX();
        }
    }

    YAnimator {
        id: moveY

        target: logo
        onFinished: {
            root.goingDown = !root.goingDown;
            root.bounce();
            root.runY();
        }
    }
}
