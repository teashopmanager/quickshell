import QtQuick
import QtQuick.Shapes
import QtQuick.Window
import ".."
/**
 * BarGroup.qml
 * ------------------------------------------------------------
 * A group of modules. Created by BarSection from the layout; you
 * never need to edit this file. How it's drawn depends on "groups"
 * in the style:
 *   none       nothing, modules side by side
 *   fill       filled rounded group, accent color when highlighted
 *   outline    thin border, accent border when highlighted
 *   island     own island with a background and a border
 *   powerline  colored segment with an arrow toward its neighbor
 *              (groups in the center get an arrow on both sides)
 *   tab        tab hanging from the screen edge
 * Takes no space when every module in it is hidden (e.g. Recording). It is
 * never hidden with "visible": hidden parents hide their children too, so a
 * module could then never show itself again (Caps Lock, weather, ...).
 * Works for every bar position: "along" is the bar's direction
 * (left→right, or top→bottom in a vertical bar), "across" the other one.
 *
 * Text color: each group works out the color behind its modules (its own
 * color, or for clear groups the wallpaper under it, see BarBackdrop) and
 * switches its modules to dark text (onColor) when that reads better.
 *
 * Edit mode (BarEditor): every module gets a BarEditOverlay on top, and an
 * empty BarDropSlot follows the group for dropping a new group there.
 */
Item {
    id: root

    // ============================================================
    // CONTENT
    // ============================================================
    // Module names, e.g. ["volume", "network"]. Set by BarSection.
    property var modules: []
    // The BarModules for this screen (name → module).
    property var registry: null
    property var created: []
    // Where this group is in the layout (set by BarSection, used by edit mode).
    property string side: ""
    property int groupIndex: 0
    // Space before the group (BarSection sets it when a group with
    // content comes before this one). Replaces the section's spacing.
    property int leadingGap: 0
    // ============================================================
    // ROLE AND COLORS (set by BarSection)
    // ============================================================
    // Highlighted group: the one with the clock.
    property bool highlight: false
    // The window title's group; only drawn in island and tab styles.
    property bool title: false
    // Powerline: this segment's color, and the colors next to it.
    property color segmentColor: BarColors.surface
    // Color before the group (left/up) and after it (right/down):
    // the nearest visible neighbor's color, or the bar's color.
    property color startNeighbor: BarColors.barColor
    property color endNeighbor: BarColors.barColor
    // Where the arrows go: "start" (left/up), "end" (right/down) or "both".
    property string arrowSide: "start"
    // Space the whole group may use (set by BarSection), 0 = no limit.
    // Its modules get it minus the group's own padding and arrows.
    property int room: 0
    // ============================================================
    // LOOK
    // ============================================================
    readonly property bool vertical: BarStyle.vertical
    readonly property string kind: title && !["island", "tab"].includes(BarStyle.groupStyle) ? "none" : BarStyle.groupStyle
    readonly property bool isTab: kind === "tab"
    readonly property bool hasArrow: kind === "powerline"
    readonly property bool arrowAtStart: hasArrow && (arrowSide === "start" || arrowSide === "both")
    readonly property bool arrowAtEnd: hasArrow && (arrowSide === "end" || arrowSide === "both")
    readonly property int across: BarStyle.moduleHeight
    readonly property int arrowSize: hasArrow ? Math.round(across / 2) : 0
    // Room taken by the arrows along the bar.
    readonly property int startSize: arrowAtStart ? arrowSize : 0
    readonly property int endSize: arrowAtEnd ? arrowSize : 0
    // True when at least one module in the group is shown.
    readonly property bool hasContent: (vertical ? row.implicitHeight : row.implicitWidth) > 0
    // The group's own size along the bar: modules, padding and arrows.
    readonly property int contentLength: (vertical ? row.implicitHeight : row.implicitWidth) + BarStyle.groupPadding * 2 + startSize + endSize
    // Room for the drop slot after the group, only in edit mode.
    readonly property int slotSpace: BarEditor.active ? BarEditor.slotLength : 0
    // Accent fill for the clock's group when the clock is "fill".
    readonly property bool accentFill: highlight && BarStyle.clockStyle === "fill"
    readonly property color fillColor: {
        switch (kind) {
        case "fill": return BarStyle.rainbow ? root.segmentColor : accentFill ? BarColors.accent : BarColors.surface;
        case "tab": return BarStyle.rainbow ? root.segmentColor : accentFill ? BarColors.accent : BarColors.islandColor;
        case "island": return BarStyle.rainbow ? root.segmentColor : accentFill ? BarColors.accent : BarColors.islandColor;
        case "powerline":
            return segmentColor;
        default:
            return "transparent";
        }
    }
    // The group's own color (powerline paints the segment color).
    readonly property color groupColor: kind === "powerline" ? segmentColor : fillColor
    // True when the group has no background of its own.
    readonly property bool groupIsClear: groupColor.a <= 0.3
    // Where the group sits along the bar, as fractions of the bar's
    // length: [start, end]. Updates when groups move or resize.
    readonly property var span: {
        root.x;
        root.y;
        root.width;
        root.height;
        parent ? parent.x : 0;
        parent ? parent.y : 0;
        const length = vertical ? root.Window.height : root.Window.width;
        if (!length)
            return [0, 1];

        const p = root.mapToItem(null, 0, 0);
        return vertical ? [p.y / length, (p.y + root.height) / length] : [p.x / length, (p.x + root.width) / length];
    }
    // The wallpaper's average color under this group (null if unknown).
    // Only needed when the group is not fully solid.
    readonly property var wallpaperColor: groupColor.a < 0.99 && registry && registry.screen ? BarBackdrop.colorAt(registry.screen.name, span[0], span[1]) : null
    // The color you actually see behind the modules: the group's color on
    // top of the bar's color on top of the wallpaper. A solid group is just
    // its own color; a clear group shows the bar and the wallpaper.
    readonly property color behind: over(groupColor, over(BarColors.barColor, wallpaperColor ?? Qt.rgba(BarColors.barColor.r, BarColors.barColor.g, BarColors.barColor.b, 1)))
    // True when dark text (onAccent) is easier to read here than the
    // normal text color. Works on colored groups and on the wallpaper.
    readonly property bool lowContrast: contrast(BarColors.onAccent, behind) > contrast(BarColors.foreground, behind)
    readonly property bool hasBorder: kind === "outline" || kind === "island" || (isTab && !accentFill)
    // Divider before the group (separators), except first in the line.
    readonly property bool showSeparator: BarStyle.separators && root.leadingGap > 0 && root.hasContent && !title

    // A see-through color on top of a solid one (what the eye sees).
    function over(top, bottom) {
        const a = top.a;
        return Qt.rgba(top.r * a + bottom.r * (1 - a), top.g * a + bottom.g * (1 - a), top.b * a + bottom.b * (1 - a), 1);
    }

    // Relative luminance of a color (WCAG).
    function luminance(c) {
        const f = (v) => {
            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        };
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    }

    // Contrast ratio between two colors, 1 (none) to 21 (black on white).
    function contrast(a, b) {
        const la = luminance(a);
        const lb = luminance(b);
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
    }

    // Creates the modules listed in "modules", in order.
    function rebuild() {
        for (const item of created)
            item.destroy();
        const items = [];
        if (registry) {
            const names = Array.from(modules ?? []);
            for (let i = 0; i < names.length; i++) {
                const name = names[i];
                const component = registry.get(name);
                if (!component)
                    continue;
                const item = component.createObject(row);
                if (!item)
                    continue;
                // The folder name, so the module finds its own look and color.
                if ("moduleName" in item)
                    item.moduleName = name;
                // Modules that need the screen (Workspaces) declare "screen".
                // A read-only "screen" is skipped, so one module can never
                // stop the rest of the group from being created.
                if ("screen" in item) {
                    try {
                        item.screen = registry.screen;
                    } catch (error) {
                        console.warn("Bar: module \"" + name + "\" has a read-only screen property - skipped");
                    }
                }
                // Dark text when the color behind the module (the group's,
                // or the wallpaper's for clear groups) makes normal text hard to read.
                if ("onColor" in item)
                    item.onColor = Qt.binding(() => root.lowContrast);
                // Space for the module: the group's room minus its padding,
                // arrows and the gap before it.
                if ("room" in item)
                    item.room = Qt.binding(() => root.room > 0 ? Math.max(1, root.room - root.leadingGap - BarStyle.groupPadding * 2 - root.startSize - root.endSize) : 0);
                // Edit mode: drag frame and drop zone over the module.
                // Created next to the module, so the module's own layout
                // (Row, Repeater, ...) is never touched.
                const overlay = editOverlay.createObject(body, {
                    "module": item,
                    "name": name,
                    "side": root.side,
                    "groupIndex": root.groupIndex,
                    "moduleIndex": i,
                    "lastIndex": names.length - 1,
                    "screenName": registry.screen ? registry.screen.name : ""
                });
                items.push(item);
                if (overlay)
                    items.push(overlay);
            }
        }
        created = items;
    }

    // Empty groups take no space (but keep their drop slot in edit mode).
    implicitWidth: vertical ? across : (hasContent ? leadingGap + contentLength : 0) + slotSpace
    implicitHeight: vertical ? (hasContent ? leadingGap + contentLength : 0) + slotSpace : across
    onModulesChanged: Qt.callLater(rebuild)
    onRegistryChanged: Qt.callLater(rebuild)
    Component.onCompleted: Qt.callLater(rebuild)

    Component {
        id: editOverlay

        BarEditOverlay {
        }

    }

    // The group itself. In edit mode it leaves room for the drop slot.
    // Never hidden, so the modules inside can always show themselves;
    // it is just 0 long while the group is empty.
    Item {
        id: body

        x: root.vertical || !root.hasContent ? 0 : root.leadingGap
        y: root.vertical && root.hasContent ? root.leadingGap : 0
        width: root.vertical ? root.width : (root.hasContent ? root.contentLength : 0)
        height: root.vertical ? (root.hasContent ? root.contentLength : 0) : root.height

        // Background and border. Tabs reach past the screen edge, so only
        // the corners facing the desktop are rounded.
        Rectangle {
            readonly property int reach: root.isTab ? radius : 0
            readonly property string edge: BarStyle.position

            x: (root.vertical ? 0 : root.startSize) - (edge === "left" ? reach : 0)
            y: (root.vertical ? root.startSize : 0) - (edge === "top" ? reach : 0)
            width: parent.width - (root.vertical ? 0 : root.startSize + root.endSize) + (root.vertical ? reach : 0)
            height: parent.height - (root.vertical ? root.startSize + root.endSize : 0) + (root.vertical ? 0 : reach)
            visible: root.hasContent
            radius: root.hasArrow ? 0 : BarStyle.groupRadius
            color: root.fillColor
            border.width: root.hasBorder ? 1 : 0
            border.color: root.kind === "outline" && root.highlight ? BarColors.accent : BarColors.border
        }

        // Powerline arrows: the neighbor's color behind, this segment's
        // color in the arrow. One at the start, one at the end, or both.
        BarArrow {
            visible: root.arrowAtStart && root.hasContent
            atStart: true
            behindColor: root.startNeighbor
            fill: root.segmentColor
            vertical: root.vertical
            size: root.arrowSize
        }

        BarArrow {
            visible: root.arrowAtEnd && root.hasContent
            atStart: false
            behindColor: root.endNeighbor
            fill: root.segmentColor
            vertical: root.vertical
            size: root.arrowSize
        }

        // Divider between groups (separators).
        Rectangle {
            visible: root.showSeparator
            color: BarColors.border
            width: root.vertical ? Math.round(parent.width * 0.5) : 1
            height: root.vertical ? 1 : Math.round(parent.height * 0.5)
            x: root.vertical ? Math.round((parent.width - width) / 2) : 0
            y: root.vertical ? 0 : Math.round((parent.height - height) / 2)
        }

        // The modules go here: a row, or a column in a vertical bar.
        Grid {
            id: row

            readonly property int start: root.startSize + BarStyle.groupPadding

            rows: root.vertical ? -1 : 1
            columns: root.vertical ? 1 : -1
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter
            x: root.vertical ? Math.round((parent.width - width) / 2) : start
            y: root.vertical ? start : Math.round((parent.height - height) / 2)
        }
    }

    // Edit mode: drop here to make a new group after this one.
    BarDropSlot {
        side: root.side
        group: root.groupIndex + 1
        x: root.vertical ? Math.round((root.width - width) / 2) : body.x + body.width
        y: root.vertical ? body.y + body.height : Math.round((root.height - height) / 2)
    }
}
