/**
 * LoginBackground.qml
 * ------------------------------------------------------------
 * The background of a login or lock style: an image (sharp, blurred or
 * darkened) over the plain login background color.
 *
 * HOW TO MODIFY:
 * - Each style sets blur (0–1) and dim (0–1); change them in the style.
 *
 * NOTE:
 * - source is a file URL; "" shows only Style.background (black).
 */

import QtQuick
import QtQuick.Effects

Item {
    id: root

    // Image as a file URL, "" = no image.
    property string source: ""
    // Blur strength 0–1 (0 = sharp).
    property real blur: 0
    // Darkening 0–1 on top of the image.
    property real dim: 0

    Rectangle {
        anchors.fill: parent
        color: Style.background
    }

    Image {
        id: image

        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        visible: root.blur <= 0 && status === Image.Ready
    }

    MultiEffect {
        anchors.fill: parent
        source: image
        visible: root.blur > 0 && image.status === Image.Ready
        blurEnabled: true
        blur: root.blur
        blurMax: 64
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: image.status === Image.Ready ? root.dim : 0
    }
}
