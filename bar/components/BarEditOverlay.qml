import QtQuick
import Quickshell
import ".."
/**
 * BarEditOverlay.qml
 * ------------------------------------------------------------
 * Laid over every module while the bar is in edit mode. BarGroup
 * creates it next to the module (not inside it, so modules built from
 * Row/Repeater like Workspaces keep their layout), and it follows the
 * module's position and size. You never need to edit this file.
 *   - a thin frame shows the module can be dragged
 *   - click to select it: the inspector opens under it (look, color,
 *     icon/text), see BarInspector.qml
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
    // This module is selected: thick frame and the inspector.
    readonly property bool selected: BarEditor.isSelected(root.side, root.groupIndex, root.moduleIndex, root.screenName)
    // Where the mouse was pressed; a drag starts after dragDistance px.
    property point pressPoint: Qt.point(0, 0)
    property bool pressed: false
    readonly property int dragDistance: 4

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

    // Tells BarEditor what the selected module can change (for the keys).
    onSelectedChanged: {
        if (root.selected)
            BarEditor.selectedOptions = BarEditor.optionsFor(root.module);

    }

    // Frame: shows the module can be dragged; thicker when selected.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: BarStyle.radius
        color: root.selected ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.22) : mouseArea.containsMouse && !BarEditor.dragging ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.15) : "transparent"
        border.width: root.selected ? 2 : 1
        border.color: root.selected ? root.accent : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.6)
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

    // Click selects, press and drag moves, right-click removes.
    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: BarEditor.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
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
            root.pressPoint = Qt.point(mouse.x, mouse.y);
            root.pressed = true;
        }
        onPositionChanged: (mouse) => {
            if (!root.pressed)
                return ;

            if (!BarEditor.dragging && Math.abs(mouse.x - root.pressPoint.x) + Math.abs(mouse.y - root.pressPoint.y) >= root.dragDistance)
                BarEditor.begin({
                "side": root.side,
                "group": root.groupIndex,
                "index": root.moduleIndex
            }, root.name, root.screenName, mapToItem(null, mouse.x, mouse.y));
            if (BarEditor.dragging)
                BarEditor.moveGhost(mapToItem(null, mouse.x, mouse.y));

        }
        onReleased: (mouse) => {
            if (!root.pressed)
                return ;

            root.pressed = false;
            if (BarEditor.dragging)
                BarEditor.finish();
            else
                BarEditor.select({
                "name": root.name,
                "side": root.side,
                "group": root.groupIndex,
                "index": root.moduleIndex,
                "screen": root.screenName
            });
        }
        onCanceled: {
            root.pressed = false;
            BarEditor.cancel();
        }
        // Swallow scrolling, so volume/brightness don't change while editing.
        onWheel: (wheel) => {
            wheel.accepted = true;
        }
    }

    // The inspector, under the selected module.
    LazyLoader {
        active: root.selected && root.visible && !BarEditor.dragging

        BarPopout {
            module: root
            // Key N opens the Add plugin list here instead of the inspector.
            content: BarEditor.picker !== null && BarEditor.picker.place === "after" ? picker : inspector
            // The inspector gets the keyboard from Hyprland, so it passes
            // the edit mode keys on (same as the bar does).
            keyHandler: (event) => {
                return BarEditor.handleKey(event.key, event.modifiers, root.screenName, event.text);
            }
        }

    }

    Component {
        id: picker

        BarAddPicker {
        }

    }

    Component {
        id: inspector

        BarInspector {
            module: root.module
            name: root.name
        }

    }

}
