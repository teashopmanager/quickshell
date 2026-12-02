/**
 * services/ServiceRow.qml
 * ------------------------------------------------------------
 * Purpose: one service in the services plugin's card: its name, running
 * or stopped, and a start / stop button.
 *
 * HOW TO MODIFY:
 *   width / height below; the button glyphs are play and stop.
 */
import "../.."
import "../../components"
import QtQuick

Item {
    id: row

    // {unit, name, active} from the services plugin.
    required property var modelData

    signal toggled(var service)

    width: 230
    height: 26

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: row.modelData.name
        color: BarColors.foreground
        font.family: BarStyle.font
        font.pixelSize: BarStyle.fontSize - 1
    }

    Text {
        anchors.right: button.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: row.modelData.active ? "running" : "stopped"
        color: row.modelData.active ? BarColors.success : BarColors.muted
        font.family: BarStyle.font
        font.pixelSize: BarStyle.fontSize - 2
    }

    BarIconButton {
        id: button

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        icon: row.modelData.active ? "\u{F04DB}" : "\u{F040A}"
        glyphColor: row.modelData.active ? BarColors.error : BarColors.success
        onClicked: row.toggled(row.modelData)
    }

}
