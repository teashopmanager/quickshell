/**
 * Battery.qml
 * ------------------------------------------------------------
 * Submenu inside Setup › Power: battery status, power profile and charge limit
 * (Setup › Power › Battery).
 *
 * RESPONSIBILITY:
 * - First row: charge, state and battery health (information only).
 * - Power profile: Power saver, Balanced or Performance, the current one
 *   checked. Only the profiles this computer has are shown.
 * - Charge limit: Full, Adaptive (if the battery has it) or a percent.
 *
 * HOW TO MODIFY:
 * - Change the offered limits in limits.
 * - Change names and descriptions of the profiles in profileInfo.
 * - Change how settings are read and written in battery/battery.sh.
 *
 * NOTE:
 * - Settings pattern: battery.sh prints JSON for status and again after
 *   every change; errors go to notify-send.
 * - The charge limit needs the sudoers rule described in battery.sh
 *   (/etc/sudoers.d/20-battery-limit, the same one the old toggle used).
 * - Created by Power.qml, whose refresh() also refreshes this one.
 * - Routes: setup.power.battery, setup.power.battery.power-profile,
 *   setup.power.battery.charge-limit
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("battery/battery.sh").toString().replace("file://", "")
    // From battery.sh status: capacity, state, health, limitAvailable, limit,
    // chargeType, chargeTypes, profile, profiles.
    property var info: ({
    })
    // Charge limits offered, in percent (100 = full, "adaptive" = Dell's own mode).
    readonly property var limits: [100, "adaptive", 90, 80, 70, 60]
    // Profile id: [glyph, label, description].
    readonly property var profileInfo: ({
        "power-saver": ["\u{F032A}", "Power saver", "Longer battery life, lower performance"],
        "balanced": ["\u{F0A7A}", "Balanced", "The default: performance when needed"],
        "performance": ["\u{F0E4E}", "Performance", "Fastest, uses more power and runs warmer"]
    })
    // The current charge limit as one of limits.
    readonly property var currentLimit: root.info.chargeType === "Adaptive" ? "adaptive" : root.info.chargeType === "Standard" || (root.info.limit ?? 100) >= 100 ? 100 : root.info.limit
    readonly property bool hasAdaptive: (root.info.chargeTypes ?? []).indexOf("Adaptive") >= 0

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F0079}"
    // Main text of the entry and the submenu title.
    property string label: "Battery"
    // Secondary text below the label.
    property string description: root.info.capacity === undefined ? "Power profile and charge limit" : root.info.capacity + " %  ·  " + root.profileName(root.info.profile) + "  ·  " + root.limitText(root.currentLimit)
    // Extra words that make the entry show up in search.
    property var keywords: ["battery", "power", "profile", "saver", "performance", "charge", "limit", "batteri", "laddning", "ström"]

    property var rows: [{
        "icon": root.info.state === "Charging" ? "\u{F0084}" : "\u{F0079}",
        "label": (root.info.capacity ?? "?") + " %  ·  " + (root.info.state ?? "Unknown"),
        "description": root.info.health ? "Health " + root.info.health + " % of the original capacity" : "Battery status",
        "keywords": ["status", "health", "capacity", "hälsa"]
    }, {
        "icon": "\u{F0A7A}",
        "label": "Power profile",
        "description": "Current: " + root.profileName(root.info.profile),
        "keywords": ["profile", "power", "saver", "balanced", "performance", "profil"],
        "rows": (root.info.profiles ?? []).map((id) => {
            const p = root.profileInfo[id] ?? ["\u{F0A7A}", id, ""];
            return {
                "icon": p[0],
                "label": p[1],
                "description": p[2],
                "keywords": [id],
                "checked": root.info.profile === id,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return root.run(["profile", id]);
                }
            };
        })
    }, {
        "icon": "\u{F12A3}",
        "label": "Charge limit",
        "description": root.info.limitAvailable === false ? "Not supported on this computer" : "Current: " + root.limitText(root.currentLimit),
        "keywords": ["charge", "limit", "health", "laddning", "gräns"],
        "rows": root.info.limitAvailable === false ? [] : root.limits.filter((value) => {
            return value !== "adaptive" || root.hasAdaptive;
        }).map((value) => {
            return {
                "icon": value === 100 ? "\u{F0079}" : value === "adaptive" ? "\u{F0E7F}" : "\u{F12A3}",
                "label": root.limitText(value),
                "description": value === 100 ? "Charge to 100 % (normal)" : value === "adaptive" ? "The battery learns how you use it and picks a limit" : "Stop charging at " + value + " %, good when it is often plugged in",
                "keywords": [String(value)],
                "checked": root.currentLimit === value,
                "keepOpen": true,
                "searchable": false,
                "action": () => {
                    return root.run(["limit", String(value)]);
                }
            };
        })
    }]

    // "Balanced", or the id when it is unknown.
    function profileName(id) {
        return id ? (root.profileInfo[id] ?? [null, id])[1] : "?";
    }

    // "Full", "Adaptive" or "80 %".
    function limitText(value) {
        return value === 100 ? "Full" : value === "adaptive" ? "Adaptive" : value + " %";
    }

    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

    }

    function run(args) {
        setProcess.command = ["bash", root.script].concat(args);
        setProcess.running = true;
    }

    function read(text) {
        try {
            root.info = JSON.parse(text);
        } catch (error) {
            console.warn("Battery: could not read battery.sh output:", error);
        }
    }

    Component.onCompleted: root.refresh()

    Process {
        id: statusProcess

        command: ["bash", root.script, "status"]

        stdout: StdioCollector {
            onStreamFinished: root.read(text)
        }

    }

    Process {
        id: setProcess

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    root.read(text);

            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    Quickshell.execDetached(["notify-send", "-a", "Battery", "Could not change the setting", text.trim()]);

            }
        }

    }

}
