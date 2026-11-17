pragma Singleton

/**
 * KeybindsService.qml
 * ------------------------------------------------------------
 * Reads the active Hyprland keybinds with their descriptions. Shared by every
 * part of the shell that shows keybinds.
 *
 * RESPONSIBILITY:
 * - Runs `hyprctl binds -j` and parses the result.
 * - Converts modifier masks and mouse buttons to readable text.
 * - Refreshes automatically when Hyprland reloads its config.
 *
 * HOW TO MODIFY:
 * - Change modifierNames to rename or reorder modifiers.
 * - Change mouseNames to rename mouse buttons.
 * - Set onlyDescribed to true to hide binds without a description.
 *
 * NOTE:
 * - Each bind has: shortcut, description, dispatcher, arg, submap.
 * - description falls back to "dispatcher arg" when none is set.
 * - Descriptions come from Hyprland, so they must be part of the
 *   bind itself, not only a comment in keybinds.lua.
 * - This service contains no visual interface.
 */

import QtQuick
import Quickshell
import Quickshell.Hyprland as Hypr
import Quickshell.Io

Singleton {
    id: root

    // Active keybinds in the order Hyprland reports them.
    property var binds: []
    // Loading and error states.
    property bool loading: false
    property string error: ""
    // Hides binds without a description when true.
    property bool onlyDescribed: false

    // Modifier bits from Hyprland, in display order.
    readonly property var modifierNames: [{
        "bit": 64,
        "name": "SUPER"
    }, {
        "bit": 4,
        "name": "CTRL"
    }, {
        "bit": 1,
        "name": "SHIFT"
    }, {
        "bit": 8,
        "name": "ALT"
    }]
    // Readable names for mouse buttons and scroll events.
    readonly property var mouseNames: ({
        "mouse:272": "Left Click",
        "mouse:273": "Right Click",
        "mouse:274": "Middle Click",
        "mouse_up": "Scroll Up",
        "mouse_down": "Scroll Down",
        "mouse_left": "Scroll Left",
        "mouse_right": "Scroll Right"
    })

    // Reloads the keybinds from Hyprland.
    function refresh() {
        if (bindsProcess.running)
            return ;

        root.loading = true;
        root.error = "";
        bindsProcess.running = true;
    }

    // Turns a modifier mask into text, e.g. 65 -> "SUPER + SHIFT".
    function modifiersFromMask(mask) {
        return root.modifierNames.filter((modifier) => {
            return mask & modifier.bit;
        }).map((modifier) => {
            return modifier.name;
        }).join(" + ");
    }

    // Turns a key into readable text, e.g. "mouse:272" -> "Left Click".
    function keyName(key) {
        const text = String(key || "");
        if (root.mouseNames[text])
            return root.mouseNames[text];

        return text.length === 1 ? text.toUpperCase() : text;
    }

    // Builds a readable bind object from Hyprland's JSON.
    function makeBind(raw) {
        const modifiers = root.modifiersFromMask(raw.modmask || 0);
        const key = root.keyName(raw.key);
        const shortcut = modifiers === "" ? key : modifiers + " + " + key;
        const fallback = [raw.dispatcher, raw.arg].filter((part) => {
            return part;
        }).join(" ");
        const description = String(raw.description || "").trim();
        return {
            "shortcut": shortcut,
            "description": description !== "" ? description : fallback,
            "hasDescription": description !== "",
            "dispatcher": String(raw.dispatcher || ""),
            "arg": String(raw.arg || ""),
            "submap": String(raw.submap || "")
        };
    }

    // Loads once when the shell starts.
    Component.onCompleted: root.refresh()

    // Reads the active binds as JSON.
    Process {
        id: bindsProcess

        command: ["hyprctl", "binds", "-j"]
        onExited: function(code) {
            root.loading = false;
            if (code !== 0 && root.error === "")
                root.error = "Failed to read keybinds";

        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const response = JSON.parse(text);
                    if (!Array.isArray(response)) {
                        root.error = "Unexpected keybind data";
                        return ;
                    }
                    root.binds = response.map(root.makeBind).filter((bind) => {
                        return !root.onlyDescribed || bind.hasDescription;
                    });
                } catch (exception) {
                    root.error = "Failed to parse keybinds";
                    console.warn("KeybindsService:", exception);
                }
            }
        }

    }

    // Refreshes when Hyprland reloads its configuration.
    Connections {
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.refresh();

        }

        target: Hypr.Hyprland
    }

}
