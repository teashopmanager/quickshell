import QtQuick

// One row in a DropMenu.
Rectangle {
    id: row

    property string text: ""
    property string icon: ""
    property bool selected: false

    signal clicked()

    width: parent ? parent.width : 0
    height: Style.px(44)
    radius: Style.px(8)
    color: mouse.containsMouse ? Style.surfaceHover : selected ? "#222222" : "transparent"

    Text {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: Style.px(14)
        text: (row.selected ? "󰄬" : row.icon !== "" ? row.icon : " ") + "   " + row.text
        color: row.selected ? Style.text : "#cccccc"
        font.family: Style.font
        font.pixelSize: Style.px(18)
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
