/**
 * BarModules.qml
 * ------------------------------------------------------------
 * Finds a bar module by its name. A module is a folder in modules/:
 *     modules/<name>/Module.qml
 * and <name> is what you write in a layout ("clock", "volume", ...).
 * There is no list of modules to keep up to date.
 *
 * ADD A MODULE:
 *   1. Copy the smallest module:  cp -r modules/clock modules/updates
 *   2. Change modules/updates/Module.qml.
 *   3. Write "updates" in a layout (styles/_default.jsonc or a style).
 *
 * REMOVE A MODULE: take it out of the layouts and delete its folder.
 *
 * Inside Module.qml:
 *   import "../.."              BarStyle, BarColors
 *   import "../../components"   BarModule
 *   textIcon: "upd"             short word for text styles (Terminal)
 *   property ShellScreen screen: null
 *                               only if it needs the screen; the bar sets it
 */
import QtQuick
import Quickshell

// The bar creates one BarModules per screen (Bar.qml).
QtObject {
    id: registry

    // The screen this bar is on.
    property ShellScreen screen
    // name -> Component, so each module file is compiled once.
    property var cache: ({
    })

    // Returns the module's Component, or null if there is no such folder.
    function get(name) {
        if (cache[name])
            return cache[name];

        const component = Qt.createComponent(Qt.resolvedUrl("modules/" + name + "/Module.qml"));
        if (component.status !== Component.Ready) {
            console.warn("Bar: unknown module \"" + name + "\" in a layout - is there a bar/modules/" + name + "/Module.qml?\n" + component.errorString());
            return null;
        }
        cache[name] = component;
        return component;
    }
}
