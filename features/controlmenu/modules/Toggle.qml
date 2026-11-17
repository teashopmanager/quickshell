/**
 * Toggle.qml
 * ------------------------------------------------------------
 * Control Menu module for switching desktop features on and off (Trigger ›
 * Toggle).
 *
 * RESPONSIBILITY:
 * - Shows the toggles as switches, in three groups (by order):
 *     Awake and idle:      Caffeine, Screensaver, Idle actions
 *     Screen:              Nightlight, Top Bar
 *     Wireless:            Airplane mode
 *   then the Hyprland submenu (live settings).
 * - Keeps the menu open while toggling, so the new state is visible.
 * - Runs toggle/toggles.sh to read and change the state.
 *
 * HOW TO MODIFY:
 * - ADD A TOGGLE: add a row to rows (in its group) and a matching case
 *   in toggle/toggles.sh.
 * - ADD A HYPRLAND TOGGLE: add a line to the right group list below
 *   (lookToggles, windowToggles, inputToggles, performanceToggles) and the
 *   same name in toggle/hyprland.lua.
 * - Change the nightlight temperature with TOGGLE_NIGHTLIGHT_TEMP.
 * - Power profile and charge limit have three or more choices, so they
 *   live in Setup › Power › Battery (setup/Battery.qml), not here.
 *
 * NOTE:
 * - What stops what when you are idle:
 *     Screensaver off   only the screensaver; lock, screen off and sleep still happen
 *     Caffeine on       everything, until you turn it off or reboot
 *     Idle actions off  everything, by stopping hypridle (until turned on or next login)
 * - checked: true/false shows a switch on the row.
 * - keepOpen: true runs the action without closing the menu.
 * - refresh() is called by ControlMenuService when the menu opens,
 *   and after every toggle.
 * - Hyprland toggles whose setting this Hyprland version lacks are
 *   hidden (toggles.sh status leaves them out), e.g. Pseudotile in 0.56.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "󰔡"
    // Main text of the entry and the submenu title.
    property string label: "Toggle"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "green"
    // Secondary text below the label.
    property string description: "Caffeine, screensaver, nightlight, airplane and Hyprland"
    // Extra words that make the entry show up in search.
    property var keywords: ["switch", "on", "off", "växla", "på", "av"]
    // Path to the toggle script next to this module.
    readonly property string scriptPath: Qt.resolvedUrl("toggle/toggles.sh").toString().replace("file://", "")
    // Current state of every toggle, read from the script.
    property var toggles: ({
        "caffeine": false,
        "screensaver": false,
        "idle": false,
        "nightlight": false,
        "bar": false,
        "airplane": false,
        "hyprland": {
        }
    })
    // Rows shown in the Toggle submenu, grouped by order (see the header).
    property var rows: [{
        "icon": "\u{F0176}",
        "label": "Caffeine",
        "description": "Stay awake for now: no screensaver, lock, screen off or sleep",
        "keywords": ["caffeine", "awake", "inhibit", "idle", "vaken"],
        "checked": root.toggles.caffeine === true,
        "keepOpen": true,
        "action": () => {
            return root.toggle("caffeine");
        }
    }, {
        "icon": "󱄄",
        "label": "Screensaver",
        "description": "Show the screensaver when idle (design in Style › Screensaver)",
        "keywords": ["screensaver", "skärmsläckare"],
        "checked": root.toggles.screensaver === true,
        "keepOpen": true,
        "action": () => {
            return root.toggle("screensaver");
        }
    }, {
        "icon": "󰥿",
        "label": "Idle actions",
        "description": "Screensaver, lock and screen off when idle (hypridle)",
        "keywords": ["idle", "lock", "hypridle", "lås", "inaktiv"],
        "checked": root.toggles.idle === true,
        "keepOpen": true,
        "action": () => {
            return root.toggle("idle");
        }
    }, {
        "icon": "󰖔",
        "label": "Nightlight",
        "description": "Warm colors with hyprsunset",
        "keywords": ["night", "blue light", "hyprsunset", "nattljus"],
        "checked": root.toggles.nightlight === true,
        "keepOpen": true,
        "action": () => {
            return root.toggle("nightlight");
        }
    }, {
        "icon": "󱔓",
        "label": "Top Bar",
        "description": "Show or hide the bar",
        "keywords": ["bar", "topbar", "panel"],
        "checked": root.toggles.bar === true,
        "keepOpen": true,
        "action": () => {
            return root.toggle("bar");
        }
    }, {
        "icon": "\u{F001D}",
        "label": "Airplane mode",
        "description": "Turn off Wi-Fi and Bluetooth",
        "keywords": ["airplane", "flight", "wireless", "rfkill", "flygplansläge"],
        "checked": root.toggles.airplane === true,
        "keepOpen": true,
        "action": () => {
            return root.toggle("airplane");
        }
    }, {
        "icon": "",
        "label": "Hyprland",
        "description": "Gaps, borders, blur, animations and layout",
        "keywords": ["hyprland", "window", "look", "fönster"],
        "rows": root.hyprlandRows
    }]
    // Hyprland toggles: [state key, glyph, label, description, search words],
    // one list per group, shown in this order.
    readonly property var lookToggles: [["gaps", "\u{F0577}", "Gaps", "Space between windows", ["gaps", "spacing", "mellanrum"]], ["borders", "\u{F0E7A}", "Borders", "Window borders", ["border", "kant"]], ["rounding", "\u{F1504}", "Rounding", "Rounded window corners", ["rounding", "corners", "hörn"]], ["blur", "\u{F00B5}", "Blur", "Blur behind see-through windows", ["blur", "glass"]], ["shadows", "\u{F12F5}", "Shadows", "Window shadows", ["shadow", "skugga"]], ["transparency", "\u{F05C9}", "Transparency", "See-through windows (off = all solid)", ["opacity", "transparent", "genomskinlig"]], ["animations", "\u{F0D37}", "Animations", "Window and workspace animations", ["animation", "motion"]], ["dim", "\u{F0337}", "Dim inactive", "Darken windows you are not using", ["dim", "inactive", "focus"]]]
    readonly property var windowToggles: [["master", "\u{F0574}", "Master layout", "Master layout (off = dwindle)", ["layout", "master", "dwindle", "tiling"]], ["pseudotile", "\u{F05B2}", "Pseudotile", "Windows keep their size inside their tile", ["pseudo", "tile", "size"]], ["snap", "\u{F0347}", "Snap", "Floating windows snap to edges and each other", ["snap", "magnet", "floating"]], ["resize", "\u{F0A68}", "Resize on border", "Drag a window's border to resize it", ["resize", "border", "storlek"]], ["swallow", "\u{F018D}", "Swallow", "Hide the terminal while an app it started is open", ["swallow", "terminal"]], ["backforth", "\u{F04E1}", "Workspace back and forth", "Pressing the current workspace goes back", ["workspace", "back", "previous", "arbetsyta"]]]
    readonly property var inputToggles: [["followmouse", "\u{F01BF}", "Focus follows mouse", "The window under the pointer gets focus", ["focus", "mouse", "follow", "fokus"]], ["naturalscroll", "\u{F04E2}", "Natural scroll", "Touchpad scrolls like a phone", ["scroll", "natural", "touchpad"]], ["dwt", "\u{F030C}", "Disable while typing", "Pause the touchpad while you type", ["touchpad", "typing", "palm"]], ["hidecursor", "\u{F01C0}", "Hide cursor while typing", "The pointer hides when you type", ["cursor", "pointer", "hide", "muspekare"]]]
    readonly property var performanceToggles: [["vrr", "\u{F0379}", "VRR", "Adaptive sync, if the screen supports it", ["vrr", "adaptive", "sync", "freesync"]], ["tearing", "\u{F0241}", "Tearing", "Lower input lag in games that ask for it", ["tearing", "gaming", "latency"]], ["overlay", "\u{F012A}", "FPS overlay", "Show FPS and render time in a corner", ["fps", "debug", "overlay", "performance"]]]
    readonly property var hyprlandToggles: root.lookToggles.concat(root.windowToggles, root.inputToggles, root.performanceToggles)
    // One row per Hyprland toggle that this Hyprland version has, with its
    // current state. Toggles missing from the status (a setting this version
    // doesn't have) are hidden; before the first status, all are shown.
    readonly property var hyprlandRows: root.hyprlandToggles.filter((t) => {
        const known = root.toggles.hyprland || {
        };
        return Object.keys(known).length === 0 || known[t[0]] !== undefined;
    }).map((t) => {
        return {
            "icon": t[1],
            "label": t[2],
            "description": t[3],
            "keywords": t[4],
            "checked": (root.toggles.hyprland || {
            })[t[0]] === true,
            "keepOpen": true,
            "action": () => {
                return root.toggleHyprland(t[0]);
            }
        };
    })

    // Reads the state of every toggle.
    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

    }

    // Switches one toggle, then reads the new state.
    function toggle(name) {
        if (toggleProcess.running)
            return ;

        toggleProcess.command = ["bash", root.scriptPath, "toggle", name];
        toggleProcess.running = true;
    }

    // Switches one Hyprland setting, then reads every state again.
    function toggleHyprland(name) {
        // Through bash like the other toggles, so it works without the file's +x bit.
        hyprlandProcess.command = ["bash", root.scriptPath, "toggle", "hyprland", name];
        hyprlandProcess.running = true;
    }

    // Reads the state once when the shell starts.
    Component.onCompleted: root.refresh()

    // Reads every toggle as JSON.
    Process {
        id: statusProcess

        command: ["bash", root.scriptPath, "status"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.toggles = JSON.parse(text);
                } catch (exception) {
                    console.warn("Toggle: failed to read state:", exception);
                }
            }
        }

    }

    // Switches a toggle and refreshes the state afterwards.
    Process {
        id: toggleProcess

        onExited: root.refresh()
    }

    Process {
        id: hyprlandProcess

        onExited: root.refresh()
    }

}
