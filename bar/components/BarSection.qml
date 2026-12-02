import QtQuick
import ".."
/**
 * BarSection.qml
 * ------------------------------------------------------------
 * One part of the bar: left, center or right (top, center, bottom in a
 * vertical bar). A line of groups, taken from the layout. You never
 * need to edit this file.
 *
 * Group colors are worked out automatically:
 *   - a group with "clock" in it is highlighted (accent color)
 *   - the group right after a highlighted one gets the in-between color
 *   - every other group gets the surface color
 *   - powerline arrows take the color of the nearest visible neighbor;
 *     groups in the center get arrows on both sides
 *
 * Edit mode: an empty drop slot comes first, so a module can be
 * dropped at the start of a side, or on a side with no groups.
 *
 * Edit mode: a + (BarAddButton) at the inner edge of each side opens the
 * Add plugin list: the end of the left side, both ends of the center, the
 * start of the right side.
 *
 * Room (center only): Bar.qml sets how much space the center has; the
 * group with the window title gets what the other center groups leave.
 */
Grid {
    id: root

    // The groups in this part, e.g. [["volume", "network"], ["clock"]].
    property var groups: []
    // "left", "center" or "right" (in a vertical bar: top, center, bottom).
    property string side: "right"
    // The BarModules for this screen.
    property var registry: null
    // Bumped when groups are created or removed, so colors update.
    property int built: 0
    // Rainbow: the color number of this part's first group (set by Bar.qml).
    property int colorOffset: 0
    // Center only: space this part may use (set by Bar.qml), 0 = no limit.
    // The group with "title" gets what the other groups leave over.
    property int room: 0

    // A row in a top/bottom bar, a column in a left/right bar.
    rows: BarStyle.vertical ? -1 : 1
    columns: BarStyle.vertical ? 1 : -1
    // Fill the bar across, so the groups can be centered in it.
    width: BarStyle.vertical ? (parent ? parent.width : 0) : implicitWidth
    height: BarStyle.vertical ? implicitHeight : (parent ? parent.height : 0)
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    // The groups add the space between them themselves (leadingGap), so
    // empty groups don't leave gaps behind.
    rowSpacing: 0
    columnSpacing: 0

    // True when a group with content comes before group number index
    // (or the drop slot, in edit mode).
    function contentBefore(index) {
        root.built;
        if (BarEditor.active)
            return true;

        for (let i = 0; i < index; i++) {
            const other = repeater.itemAt(i);
            if (other && other.hasContent)
                return true;

        }
        return false;
    }

    // Edit mode: + at the start of the center and right sides.
    BarAddButton {
        side: root.side
        place: "start"
        screenName: root.registry && root.registry.screen ? root.registry.screen.name : ""
        visible: BarEditor.active && root.side !== "left"
    }

    // Edit mode: drop here to make a new first group.
    BarDropSlot {
        side: root.side
        group: 0
    }

    // Width of every group except number index.
    function othersWidth(index) {
        root.built;
        let total = 0;
        for (let i = 0; i < repeater.count; i++) {
            const other = repeater.itemAt(i);
            if (i !== index && other)
                total += other.implicitWidth;
        }
        return total;
    }

    // Color of the nearest visible group from index in a direction
    // (-1 = before, 1 = after), or the bar's color if there is none.
    function neighbor(index, step) {
        root.built;
        for (let i = index + step; i >= 0 && i < repeater.count; i += step) {
            const other = repeater.itemAt(i);
            if (other && other.hasContent)
                return other.segmentColor;
        }
        return BarColors.barColor;
    }

    Repeater {
        id: repeater

        model: root.groups
        onItemAdded: root.built++
        onItemRemoved: root.built++

        delegate: BarGroup {
            required property var modelData
            required property int index
            readonly property var previous: {
                root.built;
                return index > 0 ? repeater.itemAt(index - 1) : null;
            }

            modules: modelData
            registry: root.registry
            side: root.side
            groupIndex: index
            leadingGap: root.contentBefore(index) ? BarStyle.groupSpacing : 0
            // Only the group with the window title is drawn as a title group.
            title: Array.from(modelData).indexOf("title") >= 0
            // Only the title's group is limited, so no other group's width
            // depends on it (that would be a binding loop).
            room: title && root.room > 0 ? Math.max(1, root.room - root.othersWidth(index)) : 0
            highlight: Array.from(modelData).indexOf("clock") >= 0
            // Left part: arrows point right/down. Right part: left/up.
            // Center: both ways, so a segment there is symmetric.
            arrowSide: root.side === "left" ? "end" : root.side === "center" ? "both" : "start"
            segmentColor: BarStyle.rainbow ? BarColors.groupColor(root.colorOffset + index) : highlight ? BarColors.accent : previous && previous.highlight ? BarColors.midColor : BarColors.surface
            // Nearest visible group before / after this one, or the bar.
            startNeighbor: root.neighbor(index, -1)
            endNeighbor: root.neighbor(index, 1)
        }
    }

    // Edit mode: + at the end of the left and center sides.
    BarAddButton {
        side: root.side
        place: "end"
        screenName: root.registry && root.registry.screen ? root.registry.screen.name : ""
        visible: BarEditor.active && root.side !== "right"
    }
}
