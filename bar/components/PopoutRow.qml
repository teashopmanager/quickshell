/**
 * PopoutRow.qml
 * ------------------------------------------------------------
 * Purpose: one "name  value" line in a module's popout card.
 *     PopoutRow { name: "Time left"; value: "2 h 14 min" }
 * Put several in a Column. The name is muted, the value normal.
 *
 * HOW TO MODIFY:
 *   minWidth: the card is at least this wide, so values line up.
 *   valueColor: e.g. BarColors.error for a warning value.
 */
import ".."
import QtQuick

Item {
    id: root

    property string name: ""
    property string value: ""
    property color valueColor: BarColors.foreground
    property int minWidth: 180

    implicitWidth: Math.max(minWidth, nameText.implicitWidth + valueText.implicitWidth + 24)
    implicitHeight: Math.max(nameText.implicitHeight, valueText.implicitHeight) + 4

    Text {
        id: nameText

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.name
        color: BarColors.muted
        font.family: BarStyle.font
        font.pixelSize: BarStyle.fontSize
    }

    Text {
        id: valueText

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.value
        color: root.valueColor
        font.family: BarStyle.font
        font.pixelSize: BarStyle.fontSize
    }

}
