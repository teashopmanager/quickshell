import QtQuick

// Small rounded button / label.
Rectangle {
    id: pill

    property string text: ""
    property bool active: false
    property bool interactive: true

    signal clicked()

    implicitWidth: label.implicitWidth + Style.px(30)
    implicitHeight: label.implicitHeight + Style.px(16)
    radius: height / 2
    color: interactive && (mouse.containsMouse || active) ? Style.surfaceHover : Style.surface

    Text {
        id: label
        anchors.centerIn: parent
        text: pill.text
        color: Style.text
        font.family: Style.font
        font.pixelSize: Style.px(18)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: pill.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
    }
}
