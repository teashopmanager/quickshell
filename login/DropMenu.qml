import QtQuick

// A dropdown box. Put MenuRows (or a Repeater of them) inside.
Rectangle {
    id: menu

    default property alias content: column.data

    width: Style.px(300)
    height: column.implicitHeight + Style.px(12)
    radius: Style.px(12)
    color: Style.menu
    border.color: Style.border
    border.width: 1

    // Swallow clicks so the backdrop behind doesn't close the menu
    MouseArea { anchors.fill: parent }

    Column {
        id: column
        anchors.fill: parent
        anchors.margins: Style.px(6)
        spacing: Style.px(2)
    }
}
