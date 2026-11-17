/**
 * Mouse.qml
 * ------------------------------------------------------------
 * Submenu inside Setup: mouse and touchpad (Setup › Input › Mouse & touchpad).
 *
 * HOW TO MODIFY:
 * - Change the offered steps in speeds / scrollSpeeds.
 * - Change the Hyprland options in SETTINGS in mouse/mouse.py.
 *
 * NOTE:
 * - Saved in ~/.config/hypr/config/mouse.lua and applied at once.
 *   hyprland.lua must load it after input.lua: pcall(require, "config.mouse")
 * - Natural scroll for the touchpad and mouse acceleration are in
 *   Trigger › Toggle › Hyprland.
 * - refresh() is called by Setup before the Control Menu opens.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("mouse/mouse.py").toString().replace("file://", "")
    // From mouse.py status: null = not set here (input.lua's value is used).
    property var settings: ({
    })
    // [value, label] steps; null = Default.
    readonly property var speeds: [[-0.6, "Very slow"], [-0.3, "Slow"], [null, "Default"], [0, "Normal"], [0.3, "Fast"], [0.6, "Very fast"]]
    readonly property var scrollSpeeds: [[0.5, "Slow"], [null, "Default"], [1, "Normal"], [1.5, "Fast"], [2, "Very fast"]]
    // [setting, glyph, label, steps]
    readonly property var stepSettings: [["speed", "\u{F01BF}", "Pointer speed", root.speeds], ["mousescroll", "\u{F037D}", "Mouse scroll speed", root.scrollSpeeds], ["touchpadscroll", "\u{F0A87}", "Touchpad scroll speed", root.scrollSpeeds]]
    // [setting, glyph, label, description, Hyprland's default when not set]
    readonly property var switches: [["tap", "\u{F0741}", "Tap to click", "Tap the touchpad instead of pressing it", true], ["clickfinger", "\u{F0D0F}", "Two-finger right click", "Click with two fingers for a right click", false], ["naturalmouse", "\u{F04E2}", "Natural scroll (mouse)", "The mouse wheel scrolls like a touchpad", false]]

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F037D}"
    // Main text of the entry and the submenu title.
    property string label: "Mouse & touchpad"
    // Secondary text below the label.
    property string description: "Speed, scrolling and tapping"
    // Extra words that make the entry show up in search.
    property var keywords: ["mouse", "touchpad", "trackpad", "pointer", "speed", "scroll", "tap", "mus", "styrplatta"]

    function stepName(steps, value) {
        const step = steps.find((s) => {
            return s[0] === value;
        });
        return step ? step[1] : String(value);
    }

    property var rows: root.stepSettings.map((s) => {
        const current = root.settings[s[0]] ?? null;
        return {
            "icon": s[1],
            "label": s[2],
            "description": root.stepName(s[3], current),
            "keywords": [s[0], "speed", "hastighet"],
            "rows": s[3].map((step) => {
                return {
                    "icon": s[1],
                    "label": step[1],
                    "description": step[0] === null ? "Use the value from input.lua" : String(step[0]),
                    "keywords": [],
                    "checked": current === step[0],
                    "keepOpen": true,
                    "action": () => {
                        return step[0] === null ? root.run(["reset", s[0]]) : root.run(["set", s[0], String(step[0])]);
                    }
                };
            })
        };
    }).concat(root.switches.map((s) => {
        const value = root.settings[s[0]];
        const on = value === null || value === undefined ? s[4] : value;
        return {
            "icon": s[1],
            "label": s[2],
            "description": s[3],
            "keywords": [s[0]],
            "checked": on,
            "keepOpen": true,
            "action": () => {
                return root.run(["set", s[0], on ? "false" : "true"]);
            }
        };
    }))

    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

    }

    function run(args) {
        setProcess.command = ["python3", root.script].concat(args);
        setProcess.running = true;
    }

    function read(text) {
        try {
            root.settings = JSON.parse(text);
        } catch (error) {
            console.warn("Mouse: could not read mouse.py output:", error);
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
                    Quickshell.execDetached(["notify-send", "-a", "Mouse & touchpad", "Could not change the setting", text.trim()]);

            }
        }
    }

}
