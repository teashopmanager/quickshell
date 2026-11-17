import QtQuick

// Black layer on top of everything, used to fade in and out.
// `level`: 0 = invisible, 1 = fully black.
Rectangle {
    property real level: 0

    anchors.fill: parent
    z: 1000
    color: "#000000"
    opacity: level
    visible: level > 0

    // Block clicks while (partly) faded
    MouseArea {
        anchors.fill: parent
        enabled: parent.level > 0.01
    }
}
