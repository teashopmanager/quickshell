/**
 * Power.qml
 * ------------------------------------------------------------
 * Submenu inside Setup: idle times, the laptop lid and the battery (Setup ›
 * Power).
 *
 * RESPONSIBILITY:
 * - Screensaver, Lock, Screen off and Suspend after: a submenu of
 *   times each, the current one checked (Never turns it off).
 * - Lid closed: Suspend, Lock or Do nothing.
 * - Battery: status, power profile and charge limit (Battery.qml).
 *
 * HOW TO MODIFY:
 * - Change the offered times in times.
 * - Change how settings are written in power/power.py.
 *
 * NOTE:
 * - Idle times are written to ~/.config/hypr/hypridle.conf (the old file
 *   is kept as hypridle.conf.before-quickshell); hypridle restarts.
 * - The lid setting needs the sudoers rule described in power.py.
 * - Idle actions off and Caffeine on (Trigger › Toggle) stop all idle steps.
 * - Routes: setup.power.lock-after, setup.power.lid-closed, setup.power.battery
 * - refresh() is called by Setup before the Control Menu opens.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("power/power.py").toString().replace("file://", "")
    // From power.py status: {screensaver, lock, screenoff, suspend (minutes), lid}
    property var settings: ({
    })
    // Times offered in each submenu, in minutes (0 = never).
    readonly property var times: [1, 2, 3, 5, 10, 15, 20, 30, 45, 60, 0]
    // [setting, glyph, label, what happens]
    readonly property var idleSettings: [["screensaver", "\u{F0A73}", "Screensaver after", "Start the screensaver"], ["lock", "\u{F033E}", "Lock after", "Lock the screen"], ["screenoff", "\u{F0379}", "Screen off after", "Turn the screens off"], ["suspend", "\u{F04B2}", "Suspend after", "Put the computer to sleep"]]
    readonly property var lidActions: [["suspend", "\u{F04B2}", "Suspend", "Sleep when the lid closes (default)"], ["lock", "\u{F033E}", "Lock", "Only lock the screen"], ["ignore", "\u{F05D6}", "Do nothing", "Keep running, e.g. with an external screen"]]

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F06A5}"
    // Main text of the entry and the submenu title.
    property string label: "Power"
    // Secondary text below the label.
    property string description: "Idle times, lid and battery"
    // Extra words that make the entry show up in search.
    property var keywords: ["power", "idle", "timeout", "lid", "suspend", "sleep", "screensaver", "lock", "battery", "ström", "batteri"]

    // "5 min", "1 h", "Never".
    function timeText(minutes) {
        if (!minutes)
            return "Never";

        return minutes >= 60 && minutes % 60 === 0 ? (minutes / 60) + " h" : minutes + " min";
    }

    property var rows: root.idleSettings.map((s) => {
        const current = root.settings[s[0]] ?? 0;
        return {
            "icon": s[1],
            "label": s[2],
            "description": root.timeText(current),
            "keywords": [s[0], "timeout", "minutes"],
            "rows": root.times.map((minutes) => {
                return {
                    "icon": s[1],
                    "label": root.timeText(minutes),
                    "description": minutes ? s[3] + " after " + root.timeText(minutes) + " without use" : "Never " + s[3].charAt(0).toLowerCase() + s[3].slice(1),
                    "keywords": [],
                    "checked": current === minutes,
                    "keepOpen": true,
                    "action": () => {
                        return root.run(["idle", s[0], String(minutes)]);
                    }
                };
            })
        };
    }).concat([{
        "icon": "\u{F0322}",
        "label": "Lid closed",
        "description": (root.lidActions.find((a) => {
            return a[0] === root.settings.lid;
        }) || root.lidActions[0])[2],
        "keywords": ["lid", "laptop", "close", "lock"],
        "rows": root.lidActions.map((a) => {
            return {
                "icon": a[1],
                "label": a[2],
                "description": a[3],
                "keywords": [a[0]],
                "checked": (root.settings.lid || "suspend") === a[0],
                "keepOpen": true,
                "action": () => {
                    return root.run(["lid", a[0]]);
                }
            };
        })
    }, batteryModule])

    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

        batteryModule.refresh();

    }

    function run(args) {
        setProcess.command = ["python3", root.script].concat(args);
        setProcess.running = true;
    }

    function read(text) {
        try {
            root.settings = JSON.parse(text);
        } catch (error) {
            console.warn("Power: could not read power.py output:", error);
        }
    }

    Component.onCompleted: root.refresh()

    // Battery: status, power profile and charge limit (Setup › Power › Battery).
    Battery {
        id: batteryModule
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
                    Quickshell.execDetached(["notify-send", "-a", "Power", "Could not change the setting", text.trim()]);

            }
        }
    }

}
