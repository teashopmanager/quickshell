import QtQuick
import ".."
/**
 * BarEditOverlay.qml
 * ------------------------------------------------------------
 * Laid over every module while the bar is in edit mode. BarGroup
 * creates it next to the module (not inside it, so modules built from
 * Row/Repeater like Workspaces keep their layout), and it follows the
 * module's position and size. You never need to edit this file.
 *   - a thin frame shows the module can be dragged
 *   - press and drag to move it, right-click to remove it
 *   - it is also a drop zone: the green line shows where a dragged
 *     module lands (before or after this one)
 * Clicks and scrolling don't reach the module while editing.
 */
Item {
    id: root

    // Set by BarGroup when it creates the overlay.
    // The module this overlay covers.
    property Item module: null
    property string name: ""
    property string side: ""
    property int groupIndex: 0
    property int moduleIndex: 0
    property int lastIndex: 0
    property string screenName: ""
    readonly property bool vertical: BarStyle.vertical
    // This module is the one being dragged.
    readonly property bool isDragged: BarEditor.dragging && BarEditor.from !== null && BarEditor.dragScreen === root.screenName && BarEditor.from.side === root.side && BarEditor.from.group === root.groupIndex && BarEditor.from.index === root.moduleIndex
    // Where the green line goes, if the target is in this group.
    readonly property var target: BarEditor.target
    readonly property bool inThisGroup: root.target !== null && !root.target.newGroup && root.target.side === root.side && root.target.group === root.groupIndex
    readonly property bool markBefore: root.inThisGroup && root.target.index === root.moduleIndex
    readonly property bool markAfter: root.inThisGroup && root.target.index === root.moduleIndex + 1 && root.moduleIndex === root.lastIndex
    readonly property color accent: BarColors.accent

    // Same place and size as the module (its parent is the group's row).
    x: root.module && root.module.parent ? root.module.parent.x + root.module.x : 0
    y: root.module && root.module.parent ? root.module.parent.y + root.module.y : 0
    width: root.module ? root.module.width : 0
    height: root.module ? root.module.height : 0
    z: 1000
    visible: BarEditor.active && root.module !== null && root.module.visible
    // Fades the module out while it is being dragged.
    onIsDraggedChanged: {
        if (root.module)
            root.module.opacity = root.isDragged ? 0.35 : 1;

    }

    // Frame: shows the module can be dragged.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: BarStyle.radius
        color: mouseArea.containsMouse && !BarEditor.dragging ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.15) : "transparent"
        border.width: 1
        border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.6)
    }

    // The green line: where a dropped module lands.
    Rectangle {
        visible: root.markBefore || root.markAfter
        color: root.accent
        width: root.vertical ? parent.width : 2
        height: root.vertical ? 2 : parent.height
        x: !root.vertical && root.markAfter ? parent.width - 2 : 0
        y: root.vertical && root.markAfter ? parent.height - 2 : 0
    }

    // Drop zone: the first half means "before", the second "after".
    DropArea {
        function update(drag) {
            const before = root.vertical ? drag.y < height / 2 : drag.x < width / 2;
            BarEditor.setTarget({
                "side": root.side,
                "group": root.groupIndex,
                "index": before ? root.moduleIndex : root.moduleIndex + 1,
                "newGroup": false
            });
        }

        anchors.fill: parent
        keys: ["barmodule"]
        onEntered: (drag) => {
            return update(drag);
        }
        onPositionChanged: (drag) => {
            return update(drag);
        }
        onExited: BarEditor.clearTarget(root.side, root.groupIndex, false)
    }

    // Press and drag to move, right-click to remove.
    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: BarEditor.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        onPressed: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                const side = root.side;
                const group = root.groupIndex;
                const index = root.moduleIndex;
                Qt.callLater(() => {
                    return BarEditor.remove(side, group, index);
                });
                return ;
            }
            BarEditor.begin({
                "side": root.side,
                "group": root.groupIndex,
                "index": root.moduleIndex
            }, root.name, root.screenName, mapToItem(null, mouse.x, mouse.y));
        }
        onPositionChanged: (mouse) => {
            if (BarEditor.dragging)
                BarEditor.moveGhost(mapToItem(null, mouse.x, mouse.y));

        }
        onReleased: BarEditor.finish()
        onCanceled: BarEditor.cancel()
        // Swallow scrolling, so volume/brightness don't change while editing.
        onWheel: (wheel) => {
            wheel.accepted = true;
        }
    }

}
