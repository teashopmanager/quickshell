/**
 * Plugins.qml
 * ------------------------------------------------------------
 * The bar tools shown in Style › Bar, after Style and Position.
 *
 * HOW TO MODIFY:
 * - ADD A BAR ACTION: add a row to rows; it shows in Style › Bar.
 * - Change the editing in bar/BarEditor.qml.
 *
 * NOTE:
 * - Style.qml puts these rows in its Bar submenu
 *   ([Style, Position].concat(pluginsModule.rows)), so there is no
 *   separate Plugins level in between.
 * - refresh() reads bar/modules/ again, so new plugin folders show up.
 * - Routes: style.bar.behavior, style.bar.plugin-settings, style.bar.plugins, style.bar.edit-layout,
 *   style.bar.reset-layout, style.bar.saved-bars
 */

import "../../../../bar" as TopBar
import QtQuick
import Quickshell

Scope {
    id: root

    // Rows added to Style › Bar.
    property var rows: [behavior, pluginSettings, pluginList, {
        "icon": "\u{F03EB}",
        "label": "Edit layout",
        "description": "Drag modules to new places on the bar",
        "keywords": ["bar", "layout", "move", "drag", "arrange", "edit", "redigera", "flytta"],
        "action": () => {
            return TopBar.BarEditor.start();
        }
    }, {
        "icon": "\u{F0450}",
        "label": "Reset layout",
        "description": "Use the bar style's own layout again",
        "keywords": ["bar", "layout", "reset", "default", "återställ"],
        "keepOpen": true,
        "action": () => {
            return TopBar.BarEditor.reset();
        }
    }, savedBars]

    // Reads bar/modules/ again, so new plugin folders are listed.
    function refresh() {
        TopBar.BarEditor.refresh();
    }

    // Animations, hover cards, hover sliders, card delay.
    BarBehavior {
        id: behavior
    }

    // World clocks, timer, ping, git repo, power, sun location.
    PluginSettings {
        id: pluginSettings
    }

    // Every module with an on/off switch.
    BarPlugins {
        id: pluginList
    }

    // Save, use and delete saved bars.
    BarPresets {
        id: savedBars

        onSaveRequested: saveWindow.open()
    }

    // Asks for a name; Left goes back to Style › Bar › Saved bars.
    SaveBarWindow {
        id: saveWindow

        onBackRequested: Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", "style.bar.saved-bars"])
    }

}
