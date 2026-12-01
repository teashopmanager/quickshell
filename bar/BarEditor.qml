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
 * Style › Bar › Behavior uses toggleSetting() and setPopoutDelay();
 * Saved bars uses snapshot() and isCurrent().
 *     qs ipc call baredit toggleSetting animations | popouts | expands | hoverHighlight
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
    // SELECTION (the module inspector)
    // ============================================================
    // The selected module: {name, side, group, index, screen}, or null.
    property var selected: null
    // What the selected module can change: {looks: [...], color, show}.
    // Set by its BarEditOverlay from optionsFor().
    property var selectedOptions: null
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
        root.deselect();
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
        root.deselect();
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
        root.deselect();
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

    // ============================================================
    // MODULE LOOKS (the inspector; saved as "bar": { "modules": ... })
    // ============================================================
    // Selects the module at a place, or unselects it if it already is.
    function select(spot) {
        if (root.isSelected(spot.side, spot.group, spot.index, spot.screen))
            root.deselect();
        else
            root.selected = spot;
    }

    function deselect() {
        root.selected = null;
        root.selectedOptions = null;
    }

    function isSelected(side, group, index, screen) {
        const s = root.selected;
        return s !== null && s.side === side && s.group === group && s.index === index && s.screen === screen;
    }

    // Every module place in layout order: {name, side, group, index}.
    function places() {
        const list = [];
        for (const side of ["left", "center", "right"]) {
            Array.from(BarStyle.layout[side] || []).forEach((group, groupIndex) => {
                Array.from(group).forEach((name, index) => {
                    list.push({
                        "name": name,
                        "side": side,
                        "group": groupIndex,
                        "index": index
                    });
                });
            });
        }
        return list;
    }

    // Selects the next (step 1) or previous (step -1) module.
    function selectNext(step, screen) {
        const list = root.places();
        if (list.length === 0)
            return ;

        const s = root.selected;
        const at = s ? list.findIndex((p) => {
            return p.side === s.side && p.group === s.group && p.index === s.index;
        }) : -1;
        const next = at < 0 ? (step > 0 ? 0 : list.length - 1) : (at + step + list.length) % list.length;
        const place = list[next];
        place.screen = s ? s.screen : screen;
        root.selected = place;
    }

    // What a module item can change. BarModules have every look in
    // BarStyle.moduleLooks; a module with its own "looks" list (Workspaces)
    // uses that; one with neither (Tray) has nothing to change.
    function optionsFor(item) {
        if (!item)
            return null;

        const looks = Array.isArray(item.looks) ? item.looks : ("tint" in item ? BarStyle.moduleLooks : []);
        return {
            "looks": looks,
            "color": "tint" in item || "accent" in item,
            "show": "show" in item && "tint" in item,
            "popout": "popout" in item && item.popout !== null,
            "expand": "expand" in item && item.expand !== null,
            "pulse": "pulseLabel" in item && item.pulseLabel !== "",
            "hover": "hoverOn" in item && item.clickable === true,
            "settings": "settingsRoute" in item && item.settingsRoute !== "",
            "settingsRoute": "settingsRoute" in item ? item.settingsRoute : "",
            // Modules with a value (0-1) can use every display.
            "displays": "value" in item && item.value >= 0 ? BarStyle.moduleDisplays : [],
            // The module's own variants (clock: analog, words, ...).
            "variants": Array.isArray(item.variants) ? item.variants : []
        };
    }

    // Saves one setting of one module; undefined removes it.
    function setModuleValue(name, key, value) {
        const all = JSON.parse(JSON.stringify(BarStyle.moduleOverrides || {
        }));
        const own = all[name] || {
        };
        if (value === undefined || value === null || value === "")
            delete own[key];
        else
            own[key] = value;
        if (Object.keys(own).length > 0)
            all[name] = own;
        else
            delete all[name];
        Appearance.setValue("bar", "modules", Object.keys(all).length > 0 ? all : undefined);
    }

    // The module follows the style again.
    function resetModule(name) {
        const all = JSON.parse(JSON.stringify(BarStyle.moduleOverrides || {
        }));
        delete all[name];
        Appearance.setValue("bar", "modules", Object.keys(all).length > 0 ? all : undefined);
    }

    // True when a module has any setting of its own.
    function isChanged(name) {
        const own = (BarStyle.moduleOverrides || {
        })[name];
        return own !== undefined && Object.keys(own).length > 0;
    }

    // One look for every BarModule: saved as the bar's "look", and the
    // modules' own looks are removed (colors and "show" are kept).
    function applyLookToAll(look) {
        const all = JSON.parse(JSON.stringify(BarStyle.moduleOverrides || {
        }));
        for (const name of Object.keys(all)) {
            // Workspaces keeps its own look list.
            if (!BarStyle.moduleLooks.includes(all[name].look))
                continue;

            delete all[name].look;
            if (Object.keys(all[name]).length === 0)
                delete all[name];

        }
        Appearance.setValue("bar", "modules", Object.keys(all).length > 0 ? all : undefined);
        Appearance.setValue("bar", "look", BarStyle.moduleLooks.includes(look) ? look : undefined);
    }

    // Turns one of the selected module's switches (popout, expand, pulse)
    // off, or back to on (= removed, the default).
    function flipSelected(key) {
        const s = root.selected;
        if (!s)
            return ;

        const on = BarStyle.moduleValue(s.name, key, true) !== false;
        root.setModuleValue(s.name, key, on ? false : undefined);
    }

    // Leaves edit mode and opens a module's settings in the Control Menu
    // (the bar must let go of the keyboard first).
    function openSettings(route) {
        root.stop();
        Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", route]);
    }

    // Steps a setting of the selected module through a list ("" = default first).
    function cycleSelected(key, list, step) {
        const s = root.selected;
        if (!s || list.length === 0)
            return ;

        const current = BarStyle.moduleValue(s.name, key, "");
        // Nothing saved = the first one (the default).
        const at = Math.max(0, list.indexOf(current));
        const next = list[(at + step + list.length) % list.length];
        // The default display / variant is saved as "nothing".
        const isDefault = (key === "display" || key === "variant") && next === list[0];
        root.setModuleValue(s.name, key, isDefault ? undefined : next);
    }

    // Keys in edit mode (called by Bar.qml). True when the key was used.
    //   Tab / Shift+Tab   next / previous module
    //   1-9               look number n
    //   C / Shift+C       next / previous color
    //   I                 icon and text, icon only, text only
    //   A                 the selected look on every module
    //   H / E / P / L     this module's hover card / slide-out / pulse /
    //                     highlight on or off
    //   D / Shift+D       next / previous display (bar, ring, ...)
    //   S                 the module's settings (Control Menu)
    //   V / Shift+V       next / previous variant
    //   Backspace         the module follows the style again
    //   Esc               unselect, then leave edit mode
    function handleKey(key, modifiers, screen) {
        const shift = (modifiers & Qt.ShiftModifier) !== 0;
        if (key === Qt.Key_Escape) {
            if (root.selected)
                root.deselect();
            else
                root.stop();
            return true;
        }
        if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
            root.selectNext(key === Qt.Key_Backtab || shift ? -1 : 1, screen);
            return true;
        }
        const s = root.selected;
        const options = root.selectedOptions;
        if (!s || !options)
            return false;

        if (key >= Qt.Key_1 && key <= Qt.Key_9) {
            const look = options.looks[key - Qt.Key_1];
            if (look !== undefined)
                root.setModuleValue(s.name, "look", look);

            return true;
        }
        if (key === Qt.Key_C && options.color) {
            root.cycleSelected("color", [""].concat(BarStyle.moduleColors), shift ? -1 : 1);
            return true;
        }
        if (key === Qt.Key_I && options.show) {
            root.cycleSelected("show", ["", "icon", "text"], 1);
            return true;
        }
        if (key === Qt.Key_H && options.popout) {
            root.flipSelected("popout");
            return true;
        }
        if (key === Qt.Key_E && options.expand) {
            root.flipSelected("expand");
            return true;
        }
        if (key === Qt.Key_P && options.pulse) {
            root.flipSelected("pulse");
            return true;
        }
        if (key === Qt.Key_D && options.displays.length > 0) {
            root.cycleSelected("display", options.displays, shift ? -1 : 1);
            return true;
        }
        if (key === Qt.Key_V && options.variants.length > 0) {
            root.cycleSelected("variant", options.variants, shift ? -1 : 1);
            return true;
        }
        if (key === Qt.Key_S && options.settings) {
            root.openSettings(options.settingsRoute);
            return true;
        }
        if (key === Qt.Key_L && options.hover) {
            root.flipSelected("hover");
            return true;
        }
        if (key === Qt.Key_A && options.show) {
            root.applyLookToAll(BarStyle.moduleValue(s.name, "look", BarStyle.look));
            return true;
        }
        if (key === Qt.Key_Backspace || key === Qt.Key_Delete) {
            root.resetModule(s.name);
            return true;
        }
        return false;
    }

    // ============================================================
    // BEHAVIOR (Style › Bar › Behavior, IPC "baredit")
    // ============================================================
    // Turns animations, popouts or expands on or off.
    function toggleSetting(key) {
        const current = {
            "animations": BarStyle.animate,
            "popouts": BarStyle.popouts,
            "expands": BarStyle.expands,
            "hoverHighlight": BarStyle.hoverHighlight
        };
        if (!(key in current)) {
            console.warn("BarEditor: unknown setting \"" + key + "\" (animations, popouts, expands, hoverHighlight)");
            return ;
        }
        Appearance.setValue("bar", key, !current[key]);
    }

    function setPopoutDelay(ms) {
        Appearance.setValue("bar", "popoutDelay", ms);
    }

    // ============================================================
    // SAVED BARS (Control Menu › Style › Bar › Saved bars)
    // ============================================================
    // The bar exactly as it is now, as a "bar" block: the style, and
    // everything that would otherwise come from the style file (layout,
    // look, position, compact, behavior), plus every own setting. Using
    // it later gives the same bar even if the style file has changed.
    function snapshot() {
        const own = JSON.parse(JSON.stringify(BarStyle.settings || {
        }));
        const bar = {
            "style": BarStyle.style,
            "position": BarStyle.position,
            "compact": BarStyle.compact,
            "look": BarStyle.look,
            "animations": BarStyle.animate,
            "popouts": BarStyle.popouts,
            "expands": BarStyle.expands,
            "hoverHighlight": BarStyle.hoverHighlight,
            "popoutDelay": BarStyle.popoutDelay,
            "layout": root.clean(JSON.parse(JSON.stringify(BarStyle.wantedLayout))),
            "modules": JSON.parse(JSON.stringify(BarStyle.moduleOverrides || {
            }))
        };
        // Everything else you set yourself (height, opacity, clock24, ...).
        for (const key of Object.keys(own)) {
            if (!(key in bar))
                bar[key] = own[key];

        }
        return root.canonical(bar);
    }

    // A copy with every object's keys sorted, so two equal bars give the
    // same JSON text (used to mark the saved bar that is in use).
    function canonical(value) {
        if (Array.isArray(value))
            return value.map(root.canonical);

        if (value !== null && typeof value === "object") {
            const result = {
            };
            for (const key of Object.keys(value).sort())
                result[key] = root.canonical(value[key]);
            return result;
        }
        return value;
    }

    // True when a saved bar is the bar you have now.
    function isCurrent(saved) {
        return JSON.stringify(root.canonical(saved || {
        })) === JSON.stringify(root.snapshot());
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

        // qs ipc call baredit toggleSetting animations | popouts | expands | hoverHighlight
        function toggleSetting(key: string): void {
            root.toggleSetting(key);
        }

        target: "baredit"
    }

}
