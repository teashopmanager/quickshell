import QtQuick
import ".."
/**
 * BarDropSlot.qml
 * ------------------------------------------------------------
 * An empty slot between groups, only shown in edit mode. A module dropped here
 * becomes its own new group at that place.
 */
Item {
    id: root

    // Which side, and the group index the new group gets.
    property string side: ""
    property int group: 0
    readonly property var target: BarEditor.target
    readonly property bool marked: root.target !== null && root.target.newGroup && root.target.side === root.side && root.target.group === root.group
    readonly property color accent: BarColors.accent

    visible: BarEditor.active
    implicitWidth: BarStyle.vertical ? BarStyle.moduleHeight : BarEditor.slotLength
    implicitHeight: BarStyle.vertical ? BarEditor.slotLength : BarStyle.moduleHeight
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Math.min(width, height) / 3
        color: root.marked ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35) : "transparent"
        border.width: 1
        border.color: root.marked ? root.accent : BarColors.border
    }

    DropArea {
        anchors.fill: parent
        keys: ["barmodule"]
        onEntered: BarEditor.setTarget({
            "side": root.side,
            "group": root.group,
            "index": 0,
            "newGroup": true
        })
        onExited: BarEditor.clearTarget(root.side, root.group, true)
    }

}
