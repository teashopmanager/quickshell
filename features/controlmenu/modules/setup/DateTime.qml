/**
 * DateTime.qml
 * ------------------------------------------------------------
 * Submenu inside Setup for the date and time (Setup › System › Date & Time).
 *
 * RESPONSIBILITY:
 * - Timezone: opens a searchable list (TimezoneWindow.qml).
 * - Automatic time: network time sync on/off (NTP).
 * - 24-hour clock and Show seconds: how the bar's clock looks.
 *
 * HOW TO MODIFY:
 * - Change the system commands in datetime/datetime.sh.
 * - Change the timezone list in TimezoneWindow.qml.
 * - The clock settings are saved as "bar": { "clock24", "clockSeconds" }
 *   in state/appearance.json; the clock is bar/modules/clock/Module.qml.
 *
 * NOTE:
 * - Timezone and NTP need the sudoers rule described in datetime.sh.
 * - Setting a timezone restarts Quickshell, so the clock follows.
 * - refresh() is called by Setup before the Control Menu opens.
 */

import "../../../../appearance" as Style
import "../../../../bar" as TopBar
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("datetime/datetime.sh").toString().replace("file://", "")
    // From datetime.sh status.
    property string timezone: ""
    property bool ntp: true
    // Bar clock settings (BarStyle reads them from appearance.json).
    readonly property bool clock24: TopBar.BarStyle.clock24
    readonly property bool clockSeconds: TopBar.BarStyle.clockSeconds
    // Glyph shown in the entry's icon box.
    property string icon: "\u{F00F0}"
    // Main text of the entry and the submenu title.
    property string label: "Date & Time"
    // Secondary text below the label.
    property string description: root.timezone !== "" ? root.timezone : "Timezone, automatic time and clock"
    // Extra words that make the entry show up in search.
    property var keywords: ["date", "time", "timezone", "clock", "ntp", "tid", "tidszon", "klocka", "datum"]
    // Rows shown in the Date & Time submenu.
    property var rows: [{
        "icon": "\u{F01E7}",
        "label": "Timezone",
        "description": root.timezone !== "" ? root.timezone : "Choose your timezone",
        "keywords": ["timezone", "zone", "region", "city", "tidszon"],
        "action": () => {
            return timezoneWindow.open(root.timezone);
        }
    }, {
        "icon": "\u{F0B4F}",
        "label": "Automatic time",
        "description": "Keep the clock right with network time (NTP)",
        "keywords": ["ntp", "sync", "automatic", "network", "automatisk"],
        "checked": root.ntp,
        "keepOpen": true,
        "action": () => {
            return root.run(["ntp", root.ntp ? "off" : "on"]);
        }
    }, {
        "icon": "\u{F0150}",
        "label": "24-hour clock",
        "description": root.clock24 ? "14:30 on the bar" : "2:30 PM on the bar",
        "keywords": ["24", "12", "hour", "am", "pm", "format", "timme"],
        "checked": root.clock24,
        "keepOpen": true,
        "action": () => {
            return root.setBar("clock24", !root.clock24);
        }
    }, {
        "icon": "\u{F051B}",
        "label": "Show seconds",
        "description": "Seconds on the bar's clock",
        "keywords": ["seconds", "sekunder"],
        "checked": root.clockSeconds,
        "keepOpen": true,
        "action": () => {
            return root.setBar("clockSeconds", !root.clockSeconds);
        }
    }]

    // Reads the timezone and NTP state.
    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

    }

    // Runs datetime.sh with arguments, then reads the state again.
    function run(args) {
        actionProcess.command = [root.script].concat(args);
        actionProcess.running = true;
    }

    // Changes a bar setting at once and saves it to appearance.json.
    function setBar(key, value) {
        Style.Appearance.setValue("bar", key, value);
    }

    // Reopens the Control Menu at Setup (Left in the timezone window).
    function openControlMenu() {
        Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", "setup"]);
    }

    Component.onCompleted: root.refresh()

    Process {
        id: statusProcess

        command: [root.script, "status"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.timezone = data.timezone || "";
                    root.ntp = data.ntp === true;
                } catch (error) {
                    console.warn("DateTime: could not read datetime.sh status:", error);
                }
            }
        }

    }

    Process {
        id: actionProcess

        onExited: root.refresh()

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    console.warn("DateTime:", text.trim());

            }
        }

    }

    // The searchable timezone list.
    TimezoneWindow {
        id: timezoneWindow

        script: root.script
        onBackRequested: root.openControlMenu()
    }

}
