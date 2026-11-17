/**
 * BarEditor.qml
 * ------------------------------------------------------------
 * Edit mode for the bar: drag modules to new places, remove them,
 * and add modules that are not on the bar yet.
 *
 * Start and stop:
 *     Control Menu › Style › Bar › Edit layout
 *     qs ipc call baredit toggle | start | stop
 *     Esc (the bar takes the keyboard while editing)
 *
 * In edit mode:
 *     drag a module        onto another module: lands on the green line
 *                          onto an empty slot:  becomes its own group
 *     right-click a module removes it from the bar
 *
 * Every change is saved as "bar": { "layout": ... } in
 * state/appearance.json, which wins over the style's layout. So your
 * layout stays the same when you change style. Control Menu › Style ›
 * Bar › Reset layout removes it, and the style's layout is used again.
 *
 * The plugin list (Control Menu › Style › Bar › Plugins) uses
 * unusedModules, usedModules, enable() and disable().
 */
import "../appearance"
import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    // True while the bar is in edit mode.
    property bool active: false
    // ============================================================
    // DRAG STATE (set by BarEditOverlay and BarDropSlot)
    // ============================================================
    property bool dragging: false
    // Where the dragged module came from: {side, group, index}.
    property var from: null
    // Where it would land: {side, group, index, newGroup}.
    property var target: null
    // Name of the dragged module, shown on the ghost.
    property string dragName: ""
    // Screen the drag happens on (each screen has its own bar).
    property string dragScreen: ""
    // Mouse position in the bar window, for the ghost.
    property point ghost: Qt.point(0, 0)
    // Size of an empty drop slot along the bar.
    readonly property int slotLength: 16
    // ============================================================
    // MODULE LISTS (for Style › Bar › Plugins)
    // ============================================================
    // Folder with one folder per module.
    readonly property string modulesDir: Quickshell.env("HOME") + "/.config/quickshell/bar/modules"
    // Every folder in bar/modules/ that has a Module.qml.
    property var availableModules: []
    // name -> short description: the first // comment line of its Module.qml.
    property var moduleDescriptions: ({
    })
    // Every module on the bar: {name, side, group}.
    readonly property var usedModules: {
        const list = [];
        for (const side of ["left", "center", "right"]) {
            Array.from(BarStyle.layout[side] || []).forEach((group, groupIndex) => {
                Array.from(group).forEach((name) => {
                    list.push({
                        "name": name,
                        "side": side,
                        "group": groupIndex
                    });
                });
            });
        }
        return list;
    }
    // Modules that exist but are not on the bar.
    readonly property var unusedModules: root.availableModules.filter((name) => {
        return !root.usedModules.some((used) => {
            return used.name === name;
        });
    })

    // ============================================================
    // EDIT MODE
    // ============================================================
    function start() {
        root.refresh();
        root.active = true;
    }

    function stop() {
        root.cancel();
        root.active = false;
    }

    function toggle() {
        if (root.active)
            root.stop();
        else
            root.start();
    }

    // ============================================================
    // DRAGGING
    // ============================================================
    // Called when a module is pressed.
    function begin(fromSpot, name, screenName, position) {
        root.from = fromSpot;
        root.dragName = name;
        root.dragScreen = screenName;
        root.ghost = position;
        root.target = null;
        root.dragging = true;
    }

    // Called while the mouse moves.
    function moveGhost(position) {
        root.ghost = position;
    }

    // Called by drop zones under the ghost.
    function setTarget(spot) {
        root.target = spot;
    }

    // Called when the ghost leaves a drop zone.
    function clearTarget(side, group, newGroup) {
        const t = root.target;
        if (t && t.side === side && t.group === group && t.newGroup === newGroup)
            root.target = null;

    }

    // Called on release: moves the module if it is over a drop zone.
    function finish() {
        const fromSpot = root.from;
        const toSpot = root.target;
        root.cancel();
        if (fromSpot && toSpot)
            Qt.callLater(() => {
            return root.move(fromSpot, toSpot);
        });

    }

    // Ends a drag without changing anything.
    function cancel() {
        root.dragging = false;
        root.from = null;
        root.target = null;
        root.dragName = "";
    }

    // ============================================================
    // LAYOUT CHANGES (each one is saved at once)
    // ============================================================
    // A copy of the current layout that can be changed freely.
    function copyLayout() {
        return JSON.parse(JSON.stringify(BarStyle.layout));
    }

    // Removes the null placeholders and the groups that became empty.
    function clean(layout) {
        const result = {
        };
        for (const side of ["left", "center", "right"]) {
            result[side] = (layout[side] || []).map((group) => {
                return group.filter((name) => {
                    return name !== null;
                });
            }).filter((group) => {
                return group.length > 0;
            });
        }
        return result;
    }

    // Shows a layout at once and saves it to appearance.json.
    // BarStyle.settings is updated directly, because the bar must not
    // wait for (or miss) the file change.
        function save(layout) {
        Appearance.setValue("bar", "layout", root.clean(layout));
    }

    // Moves a module. "from" is {side, group, index}; "to" is
    // {side, group, index, newGroup}. The old place becomes null first,
    // so the indexes of "to" stay right while inserting.
    function move(fromSpot, toSpot) {
        const layout = root.copyLayout();
        const group = (layout[fromSpot.side] || [])[fromSpot.group];
        const name = group ? group[fromSpot.index] : undefined;
        if (!name || !layout[toSpot.side])
            return ;

        group[fromSpot.index] = null;
        if (toSpot.newGroup)
            layout[toSpot.side].splice(toSpot.group, 0, [name]);
        else
            layout[toSpot.side][toSpot.group].splice(toSpot.index, 0, name);
        root.save(layout);
    }

    // Removes the module at one place.
    function remove(side, groupIndex, index) {
        const layout = root.copyLayout();
        const group = (layout[side] || [])[groupIndex];
        if (!group)
            return ;

        group[index] = null;
        root.save(layout);
    }

    // Adds a module as its own group at the end of the right side.
    function enable(name) {
        const layout = root.copyLayout();
        layout.right.push([name]);
        root.save(layout);
    }

    // Removes every copy of a module from the bar.
    function disable(name) {
        const layout = root.copyLayout();
        for (const side of ["left", "center", "right"]) {
            layout[side] = layout[side].map((group) => {
                return group.map((module) => {
                    return module === name ? null : module;
                });
            });
        }
        root.save(layout);
    }

    // Forgets your layout: the style's layout is used again.
        function reset() {
        Appearance.setValue("bar", "layout", undefined);
    }

    // A module's description, e.g. "Bluetooth on/off and the connected device's name".
    function describe(name) {
        return root.moduleDescriptions[name] || "bar/modules/" + name;
    }

    // Reads the module folders again.
    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;

    }

    Component.onCompleted: root.refresh()

    // Lists the modules with their descriptions (scripts/list_modules.sh):
    // one line each, "<name><TAB><description>".
    Process {
        id: listProcess

        command: ["bash", Quickshell.env("HOME") + "/.config/quickshell/bar/scripts/list_modules.sh", root.modulesDir]

        stdout: StdioCollector {
            onStreamFinished: {
                const names = [];
                const descriptions = {
                };
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    const name = (tab >= 0 ? line.slice(0, tab) : line).trim();
                    if (name === "")
                        continue;

                    const description = tab >= 0 ? line.slice(tab + 1).trim() : "";
                    names.push(name);
                    descriptions[name] = description;
                }
                root.availableModules = names;
                root.moduleDescriptions = descriptions;
            }
        }

    }

    // qs ipc call baredit toggle | start | stop
    IpcHandler {
        function toggle(): void {
            root.toggle();
        }

        function start(): void {
            root.start();
        }

        function stop(): void {
            root.stop();
        }

        target: "baredit"
    }

}
