/**
 * Display.qml
 * ------------------------------------------------------------
 * Submenu inside Setup for your screens (Setup › Display).
 *
 * RESPONSIBILITY:
 * - One submenu per screen: Resolution, Scale and, with more than
 *   one screen, Position and Turn off.
 * - Every change is shown at once but kept only if you choose
 *   "Keep these settings" within 15 seconds; otherwise the old
 *   settings come back by themselves (so a wrong mode can't leave
 *   you with a black screen).
 *
 * HOW TO MODIFY:
 * - Change the offered scales in scales.
 * - Change the waiting time in revertSeconds.
 * - Change how settings are applied and saved in display/display.py.
 *
 * NOTE:
 * - Kept settings go to ~/.config/hypr/config/display.lua.
 *   hyprland.lua must load it after monitors.lua:
 *       pcall(require, "config.display")
 * - Settings are per screen name, so an external screen keeps its
 *   own settings every time you connect it.
 * - refresh() is called by Setup before the Control Menu opens.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("display/display.py").toString().replace("file://", "")
    // From display.py status: [{name, description, mode, scale, x, y,
    // logicalWidth, logicalHeight, disabled, modes}]
    property var monitors: []
    // Scales offered; Hyprland picks the nearest one that fits the screen.
    readonly property var scales: [1, 1.25, 1.5, 1.6, 2, 2.4, 2.5, 3]
    readonly property int revertSeconds: 15
    // A change waiting to be kept: {output, previous, current} (specs).
    property var pending: null
    property int secondsLeft: 0

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F0379}"
    // Main text of the entry and the submenu title.
    property string label: "Display"
    // Secondary text below the label.
    property string description: root.monitors.map((m) => {
        return m.name + " " + m.width + "×" + m.height + " @" + m.refresh + "Hz ×" + m.scale;
    }).join(", ") || "Resolution, scale and position"
    // Extra words that make the entry show up in search.
    property var keywords: ["display", "monitor", "screen", "resolution", "scale", "refresh", "hz", "skärm", "upplösning"]

    // A screen's current settings as a spec for display.py.
    function specOf(m) {
        return {
            "output": m.name,
            "mode": m.mode,
            "position": m.x + "x" + m.y,
            "scale": m.scale,
            "disabled": m.disabled
        };
    }

    function args(spec) {
        return [spec.output, spec.mode, spec.position, String(spec.scale)].concat(spec.disabled ? ["off"] : []);
    }

    // "2880x1800@120.00" -> "2880×1800 · 120 Hz"
    function modeText(mode) {
        const match = mode.match(/^(\d+)x(\d+)@([\d.]+)$/);
        return match ? match[1] + "×" + match[2] + "  ·  " + Math.round(Number(match[3])) + " Hz" : mode;
    }

    // Shows a change at once and starts the countdown to undo it.
    function change(m, changes) {
        const current = Object.assign({
        }, root.specOf(m), changes);
        // A second change keeps the first "previous", so undo goes all the way back.
        const previous = root.pending && root.pending.output === m.name ? root.pending.previous : root.specOf(m);
        root.pending = {
            "output": m.name,
            "previous": previous,
            "current": current
        };
        root.secondsLeft = root.revertSeconds;
        countdown.restart();
        root.run(["apply"].concat(root.args(current)));
        Quickshell.execDetached(["notify-send", "-a", "Display", "Keep these settings?", "Choose \"Keep these settings\" in Setup › Display within " + root.revertSeconds + " seconds, or they are undone."]);
    }

    // Saves the waiting change.
    function keep() {
        if (!root.pending)
            return ;

        countdown.stop();
        root.run(["save"].concat(root.args(root.pending.current)));
        root.pending = null;
    }

    // Puts the old settings back.
    function undo() {
        if (!root.pending)
            return ;

        countdown.stop();
        root.run(["apply"].concat(root.args(root.pending.previous)));
        root.pending = null;
    }

    // Where a screen goes next to another one: [label, position].
    function positionsNextTo(m, other) {
        const s = root.specOf(m);
        const w = m.logicalWidth;
        const h = m.logicalHeight;
        return [["Right of " + other.name, (other.x + other.logicalWidth) + "x" + other.y], ["Left of " + other.name, (other.x - w) + "x" + other.y], ["Above " + other.name, other.x + "x" + (other.y - h)], ["Below " + other.name, other.x + "x" + (other.y + other.logicalHeight)]];
    }

    property var rows: {
        const list = [];
        if (root.pending)
            list.push({
            "icon": "\u{F012C}",
            "label": "Keep these settings",
            "description": "Undone in " + root.secondsLeft + " s if you don't choose this",
            "keywords": ["keep", "confirm", "save", "behåll"],
            "keepOpen": true,
            "action": () => {
                return root.keep();
            }
        }, {
            "icon": "\u{F054D}",
            "label": "Undo now",
            "description": "Go back to the settings from before",
            "keywords": ["undo", "revert", "ångra"],
            "keepOpen": true,
            "action": () => {
                return root.undo();
            }
        });

        const several = root.monitors.filter((x) => {
            return !x.disabled;
        }).length > 1;
        for (const m of root.monitors) {
            const others = root.monitors.filter((x) => {
                return x.name !== m.name && !x.disabled;
            });
            const screenRows = [{
                "icon": "\u{F0379}",
                "label": "Resolution",
                "description": root.modeText(m.mode),
                "keywords": ["resolution", "mode", "refresh", "hz", "upplösning"],
                "rows": m.modes.map((mode) => {
                    return {
                        "icon": "\u{F0379}",
                        "label": root.modeText(mode),
                        "description": mode,
                        "keywords": [],
                        "checked": mode === m.mode,
                        "keepOpen": true,
                        "action": () => {
                            return root.change(m, {
                                "mode": mode
                            });
                        }
                    };
                })
            }, {
                "icon": "\u{F0349}",
                "label": "Scale",
                "description": "×" + m.scale + "  ·  looks like " + m.logicalWidth + "×" + m.logicalHeight,
                "keywords": ["scale", "zoom", "size", "hidpi", "skala"],
                "rows": root.scales.map((scale) => {
                    return {
                        "icon": "\u{F0349}",
                        "label": "×" + scale,
                        "description": "Looks like " + Math.round(m.width / scale) + "×" + Math.round(m.height / scale),
                        "keywords": [],
                        "checked": Math.abs(scale - m.scale) < 0.01,
                        "keepOpen": true,
                        "action": () => {
                            return root.change(m, {
                                "scale": scale
                            });
                        }
                    };
                })
            }];
            if (others.length > 0)
                screenRows.push({
                "icon": "\u{F0A48}",
                "label": "Position",
                "description": m.x + ", " + m.y,
                "keywords": ["position", "arrange", "left", "right", "placering"],
                // (reduce + concat: Qt's JavaScript has no flatMap)
                "rows": others.reduce((all, other) => {
                    return all.concat(root.positionsNextTo(m, other));
                }, []).map((p) => {
                    return {
                        "icon": "\u{F0A48}",
                        "label": p[0],
                        "description": p[1].replace("x", ", "),
                        "keywords": [],
                        "keepOpen": true,
                        "action": () => {
                            return root.change(m, {
                                "position": p[1]
                            });
                        }
                    };
                })
            });

            // Turning a screen off is only offered while another one is on.
            if (several || m.disabled)
                screenRows.push({
                "icon": "\u{F0379}",
                "label": m.disabled ? "Turn on" : "Turn off",
                "description": m.disabled ? "Use this screen again" : "Use only the other screen(s)",
                "keywords": ["off", "on", "disable", "enable", "av", "på"],
                "keepOpen": true,
                "action": () => {
                    return root.change(m, {
                        "disabled": !m.disabled
                    });
                }
            });

            list.push({
                "icon": "\u{F0379}",
                "label": m.name + (m.description ? "  ·  " + m.description : ""),
                "description": m.disabled ? "Off" : root.modeText(m.mode) + "  ·  ×" + m.scale,
                "keywords": [m.name, "screen", "monitor"],
                "rows": screenRows
            });
        }
        return list;
    }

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
            root.monitors = JSON.parse(text);
        } catch (error) {
            console.warn("Display: could not read display.py output:", error);
        }
    }

    Component.onCompleted: root.refresh()

    // Counts down; at 0 the old settings come back.
    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: {
            root.secondsLeft -= 1;
            if (root.secondsLeft <= 0) {
                root.undo();
                Quickshell.execDetached(["notify-send", "-a", "Display", "Display settings undone", "They weren't kept within " + root.revertSeconds + " seconds."]);
            }
        }
    }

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
                    Quickshell.execDetached(["notify-send", "-a", "Display", "Could not change the screen", text.trim()]);

            }
        }
    }

}
