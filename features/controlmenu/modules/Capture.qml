/**
 * Capture.qml
 * ------------------------------------------------------------
 * Control Menu module for screenshots, recordings and colors.
 *
 * RESPONSIBILITY:
 * - Shows a Capture submenu in the Control Menu:
 *     Capture › Screenshot › Region / Window / Display
 *     Capture › Recording  › Region / Display
 *     Capture › Color Picker
 * - Runs capture/capture.sh for each action.
 * - Uses omasnap, gpu-screen-recorder and hyprpicker.
 *
 * HOW TO MODIFY:
 * - Add or remove rows in rows. A row with rows is a submenu.
 * - Change the recording folder or delay with the environment
 *   variables described in capture/capture.sh.
 * - Change the capture commands in capture/capture.sh.
 *
 * NOTE:
 * - The Control Menu closes before an action runs, and the
 *   script waits briefly so the menu is not captured.
 * - While recording, a "Stop recording" row is shown first, the
 *   entry's icon turns into a red record dot and its description
 *   says "Recording…". The state is checked each time the
 *   Control Menu opens (refresh()).
 * - Opening a recording entry while recording also stops it, and
 *   so does clicking the "Recording" notification.
 * - omasnap decides in its editor whether a screenshot is
 *   copied, saved or both.
 */

import "../../../services" as Services
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // True while gpu-screen-recorder is running.
    property bool recording: false
    // Glyph shown in the entry's icon box.
    property string icon: root.recording ? "󰑊" : "󰄀"
    // Main text of the entry and the submenu title.
    property string label: "Capture"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "red"
    // Secondary text below the label.
    property string description: root.recording ? "Recording… open to stop" : "Screenshots, recordings and colors"
    // Extra words that make the entry show up in search.
    property var keywords: ["screenshot", "record", "color", "skärmdump", "inspelning", "färg"]
    // Path to the capture script next to this module.
    readonly property string scriptPath: Qt.resolvedUrl("capture/capture.sh").toString().replace("file://", "")
    // Shown first while recording.
    readonly property var stopRow: ({
        "icon": "󰓛",
        "label": "Stop recording",
        "description": "Save the running recording",
        "keywords": ["stop", "recording", "end", "stoppa"],
        "action": () => {
            root.recording = false;
            return root.run(["stop"]);
        }
    })
    // Rows shown in the Capture submenu.
    property var rows: (root.recording ? [root.stopRow] : []).concat(root.captureRows)
    // The capture actions.
    readonly property var captureRows: [{
        "icon": "󰹑",
        "label": "Screenshot",
        "description": "Region, window or display with omasnap",
        "keywords": ["screenshot", "omasnap", "skärmdump"],
        "rows": [{
            "icon": "󰩭",
            "label": "Region",
            "description": "Select an area",
            "keywords": ["area", "selection", "område"],
            "action": () => {
                return root.run(["screenshot", "region"]);
            }
        }, {
            "icon": "󰖲",
            "label": "Window",
            "description": "Select a window",
            "keywords": ["window", "app", "fönster"],
            "action": () => {
                return root.run(["screenshot", "window"]);
            }
        }, {
            "icon": "󰍹",
            "label": "Display",
            "description": "The whole screen",
            "keywords": ["screen", "monitor", "fullscreen", "skärm"],
            "action": () => {
                return root.run(["screenshot", "display"]);
            }
        }]
    }, {
        "icon": "󰑋",
        "label": "Recording",
        "description": "Region or display with gpu-screen-recorder",
        "keywords": ["screenrecord", "video", "record", "inspelning"],
        "rows": [{
            "icon": "󰩭",
            "label": "Region",
            "description": "Select an area · open again to stop",
            "keywords": ["area", "selection", "område"],
            "action": () => {
                return root.run(["record", "region"]);
            }
        }, {
            "icon": "󰍹",
            "label": "Display",
            "description": "Focused monitor · open again to stop",
            "keywords": ["screen", "monitor", "fullscreen", "skärm"],
            "action": () => {
                return root.run(["record", "display"]);
            }
        }]
    }, {
        "icon": "󰈊",
        "label": "Color Picker",
        "description": "Pick a color and copy its hex value",
        "keywords": ["colour", "hex", "eyedropper", "hyprpicker", "färg"],
        "action": () => {
            return root.run(["colorpicker"]);
        }
    }, {
        "icon": "󰉏",
        "label": "Recent",
        "description": "Open the screenshots folder",
        "keywords": ["recent", "senaste", "screenshots", "skärmbilder"],
        "action": () => {
            return Services.EditorService.openFolder("~/Pictures/Screenshots");
        }
    }]

    // Runs the capture script with the given arguments.
    function run(args) {
        captureProcess.command = ["bash", root.scriptPath].concat(args);
        captureProcess.startDetached();
    }

    // Checks whether a recording is running; called when the
    // Control Menu opens.
    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

    }

    Component.onCompleted: root.refresh()

    // Runs the capture script.
    Process {
        id: captureProcess
    }

    // Reads "recording <start time>" or "idle" from capture.sh status.
    Process {
        id: statusProcess

        command: ["bash", root.scriptPath, "status"]

        stdout: StdioCollector {
            onStreamFinished: root.recording = this.text.trim().startsWith("recording")
        }

    }

}
