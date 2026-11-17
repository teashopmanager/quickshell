/**
 * Keyboard.qml
 * ------------------------------------------------------------
 * Submenu inside Setup for keyboard layouts (Setup › Input › Keyboard).
 *
 * RESPONSIBILITY:
 * - Lists the layouts in rotation; the first one is the default.
 * - Each layout has its own small submenu: Make default, Remove.
 * - Add layout opens a searchable list of every layout and variant
 *   (KeyboardLayoutWindow.qml).
 *
 * HOW TO MODIFY:
 * - Change how layouts are saved in keyboard/keyboard.py.
 * - Change the search window in KeyboardLayoutWindow.qml.
 *
 * NOTE:
 * - Saved in ~/.config/hypr/config/keyboard.lua and applied at once.
 *   hyprland.lua must load it after input.lua: require("config.keyboard")
 * - Switch between the layouts with Super+Shift+Space (keybinds.lua).
 * - There is always at least one layout; the last one can't be removed.
 * - refresh() is called by Setup before the Control Menu opens.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("keyboard/keyboard.py").toString().replace("file://", "")
    // The rotation: [{layout, variant, code, name}], first = default.
    property var layouts: []

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F030C}"
    // Main text of the entry and the submenu title.
    property string label: "Keyboard Layout"
    // Secondary text below the label.
    property string description: root.layouts.length > 0 ? root.layouts.map((l) => {
        return l.name;
    }).join(", ") : "Keyboard layouts"
    // Extra words that make the entry show up in search.
    property var keywords: ["keyboard", "layout", "language", "input", "tangentbord", "språk"]
    // One submenu per layout, then "Add layout".
    property var rows: root.layouts.map((item, index) => {
        return {
            "icon": index === 0 ? "\u{F05E0}" : "\u{F030C}",
            "label": item.name,
            "description": item.code + (index === 0 ? "  ·  default" : ""),
            "keywords": [item.code, item.layout],
            "rows": [{
                "icon": "\u{F05E0}",
                "label": "Make default",
                "description": index === 0 ? "Already the default" : "Use " + item.name + " when you log in",
                "keywords": ["default", "first", "standard"],
                "keepOpen": true,
                "action": () => {
                    return root.makeDefault(index);
                }
            }, {
                "icon": "\u{F0156}",
                "label": "Remove",
                "description": root.layouts.length === 1 ? "The last layout can't be removed" : "Take " + item.name + " out of the rotation",
                "keywords": ["remove", "delete", "ta bort"],
                // The menu stays open and goes back to the list by itself.
                "keepOpen": true,
                "action": () => {
                    return root.remove(index);
                }
            }]
        };
    }).concat([{
        "icon": "\u{F0415}",
        "label": "Add layout",
        "description": "Search every keyboard layout and variant",
        "keywords": ["add", "new", "layout", "lägg till"],
        "action": () => {
            return layoutWindow.open(root.layouts.map((l) => {
                return l.code;
            }));
        }
    }])

    // Reads the rotation.
    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

    }

    // Saves a new rotation (list of codes like "se" or "de:nodeadkeys").
    function save(codes) {
        setProcess.command = ["python3", root.script, "set"].concat(codes);
        setProcess.running = true;
    }

    function makeDefault(index) {
        const codes = root.layouts.map((l) => {
            return l.code;
        });
        const chosen = codes.splice(index, 1);
        root.save(chosen.concat(codes));
    }

    function remove(index) {
        if (root.layouts.length <= 1)
            return ;

        root.save(root.layouts.filter((l, i) => {
            return i !== index;
        }).map((l) => {
            return l.code;
        }));
    }

    // Adds a layout at the end of the rotation.
    function add(code) {
        const codes = root.layouts.map((l) => {
            return l.code;
        });
        if (!codes.includes(code))
            root.save(codes.concat([code]));

    }

    // Reopens the Control Menu at Setup › Input › Keyboard.
    function openControlMenu() {
        Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", "setup.keyboard"]);
    }

    // Reads the JSON the script prints (status and set both print it).
    function read(text) {
        try {
            root.layouts = JSON.parse(text);
        } catch (error) {
            console.warn("Keyboard: could not read keyboard.py output:", error);
        }
    }

    Component.onCompleted: root.refresh()

    Process {
        id: statusProcess

        command: ["python3", root.script, "status"]

        stdout: StdioCollector {
            onStreamFinished: root.read(text)
        }
    }

    Process {
        id: setProcess

        stdout: StdioCollector {
            onStreamFinished: root.read(text)
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    Quickshell.execDetached(["notify-send", "-a", "Keyboard", "Could not change the layouts", text.trim()]);

            }
        }
    }

    // The searchable list of every layout.
    KeyboardLayoutWindow {
        id: layoutWindow

        script: root.script
        onChosen: (code) => {
            root.add(code);
            root.openControlMenu();
        }
        onBackRequested: root.openControlMenu()
    }

}
