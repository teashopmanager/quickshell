/**
 * Trigger.qml
 * ------------------------------------------------------------
 * Control Menu module for things you trigger, like Omarchy's Trigger.
 *
 * RESPONSIBILITY:
 * - Capture, Toggle and Notifications: modules nested here.
 * - Text and media (a group: group: true, so search and routes look through it):
 *     Emoji: a searchable emoji picker (trigger/EmojiWindow.qml).
 *     Translate: the clipboard or typed text (TranslateWindow.qml).
 *     Text from screen: copies the text in a screen area (trigger/ocr.sh).
 *     QR code: read a code on screen, or show the clipboard as a code.
 *     Transcode: smaller copies of images (trigger/TranscodeWindow.qml).
 * - System tools (a group):
 *     System monitor: processes, CPU and GPU (features/sysmon).
 *     Kill window: click a window that hangs to close it (hyprctl kill).
 *     Speedtest: network and disk speed in a terminal (trigger/speedtest.sh).
 *
 * HOW TO MODIFY:
 * - Add a nested module: create an instance below with an id and
 *   put the id in rows.
 * - ADD A TOOL: add a row to the group it belongs in (Text and media or
 *   System tools); a window goes back to its group with openControlMenu(route).
 * - Change the terminal used by Speedtest with terminal.
 * - Each tool's files live in trigger/, next to this file.
 *
 * NOTE:
 * - Nested modules use Trigger's color (tint: root.tint).
 * - refresh() passes the Control Menu's refresh on, so Toggle still
 *   reads its current state before the menu opens.
 * - The windows go back to their group with Left, e.g. openAt
 *   "trigger.text-and-media" or "trigger.system-tools".
 * - Routes: trigger.notifications, trigger.text-and-media.emoji,
 *   trigger.system-tools.system-monitor, ...
 */

import "./trigger" as TriggerParts
import QtQuick
import Quickshell

Scope {
    id: root

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F0E7}"
    // Main text of the entry and the submenu title.
    property string label: "Trigger"
    // Icon color, a theme color name (see Theme.named()).
    property string tint: "yellow"
    // Secondary text below the label.
    property string description: "Capture, toggles, notifications, text and media, system tools"
    // Extra words that make the entry show up in search.
    property var keywords: ["trigger", "capture", "screenshot", "record", "toggle", "emoji", "transcode", "speedtest", "ocr", "qr", "kill", "task", "translate", "skärmdump"]
    // Terminal for the speed tests (must understand "-e command").
    readonly property string terminal: "kitty"
    readonly property string speedtestScript: Qt.resolvedUrl("trigger/speedtest.sh").toString().replace("file://", "")
    readonly property string ocrScript: Qt.resolvedUrl("trigger/ocr.sh").toString().replace("file://", "")
    readonly property string qrScript: Qt.resolvedUrl("trigger/qr.sh").toString().replace("file://", "")
    // Rows shown in the Trigger submenu: nested modules, then the groups.
    property var rows: [captureModule, toggleModule, notificationModule, {
        "icon": "\u{F0D2E}",
        "label": "Text and media",
        "description": "Emoji, translate, text from screen, QR code and transcode",
        "keywords": ["text", "media", "emoji", "translate", "ocr", "qr", "transcode"],
        "group": true,
        "rows": [{
            "icon": "\u{F0785}",
            "label": "Emoji",
            "description": "Pick an emoji and insert it",
            "keywords": ["emoji", "smiley", "emoticon", "picker"],
            "action": () => {
                return emojiWindow.open();
            }
        }, {
            "icon": "\u{F05CA}",
            "label": "Translate",
            "description": "Translate the clipboard or what you type",
            "keywords": ["translate", "language", "swedish", "english", "översätt"],
            "action": () => {
                return translateWindow.open();
            }
        }, {
            "icon": "\u{F05B7}",
            "label": "Text from screen",
            "description": "Select an area; its text is copied (OCR)",
            "keywords": ["ocr", "text", "copy", "read", "tesseract", "kopiera"],
            "action": () => {
                return Quickshell.execDetached([root.ocrScript]);
            }
        }, {
            "icon": "\u{F0432}",
            "label": "QR code",
            "description": "Read a code on screen, or make one from the clipboard",
            "keywords": ["qr", "code", "scan", "phone", "link"],
            "rows": [{
                "icon": "\u{F0A5E}",
                "label": "Read QR code",
                "description": "Select a QR code on screen; its text is copied",
                "keywords": ["read", "scan", "läs"],
                "action": () => {
                    return Quickshell.execDetached([root.qrScript, "read"]);
                }
            }, {
                "icon": "\u{F0432}",
                "label": "Show clipboard as QR code",
                "description": "Scan it with your phone to get the text or link",
                "keywords": ["create", "make", "phone", "share", "link", "telefon"],
                "action": () => {
                    return qrWindow.open();
                }
            }]
        }, {
            "icon": "\u{F0D2E}",
            "label": "Transcode",
            "description": "Make a smaller copy of an image",
            "keywords": ["transcode", "image", "resize", "compress", "photo", "bild"],
            "action": () => {
                return transcodeWindow.open();
            }
        }]
    }, {
        "icon": "\u{F0128}",
        "label": "System tools",
        "description": "System monitor, projects, kill window and speedtest",
        "keywords": ["system", "tools", "task", "kill", "speedtest", "verktyg"],
        "group": true,
        "rows": [{
            "icon": "\u{F0128}",
            "label": "System monitor",
            "description": "Processes, CPU and GPU; end or force kill programs",
            "keywords": ["task", "manager", "process", "htop", "btop", "nvtop", "cpu", "gpu", "memory", "kill", "processer"],
            "action": () => {
                return Quickshell.execDetached(["qs", "ipc", "call", "sysmon", "processes"]);
            }
        }, {
            "icon": "\u{F02A2}",
            "label": "Projects",
            "description": "Git: commit, push, branches and new GitHub repos",
            "keywords": ["git", "github", "commit", "push", "pull", "branch", "repo", "projekt"],
            "action": () => {
                return Quickshell.execDetached(["qs", "ipc", "call", "git", "open"]);
            }
        }, {
            "icon": "\u{F1564}",
            "label": "Kill window",
            "description": "Click a window that hangs to close it",
            "keywords": ["kill", "close", "frozen", "hang", "xkill", "döda"],
            "action": () => {
                return Quickshell.execDetached(["sh", "-c", "notify-send -a Trigger 'Kill window' 'Click the window to close. Esc cancels.'; hyprctl kill"]);
            }
        }, {
            "icon": "\u{F04C5}",
            "label": "Speedtest",
            "description": "Network and disk speed",
            "keywords": ["speedtest", "speed", "test", "hastighet"],
            "rows": [{
                "icon": "\u{F05A9}",
                "label": "Network speed",
                "description": "Download, upload and ping",
                "keywords": ["network", "internet", "wifi", "download", "upload", "ping", "nätverk"],
                "action": () => {
                    return root.speedtest("network");
                }
            }, {
                "icon": "\u{F02CA}",
                "label": "Disk speed",
                "description": "Write and read speed of your disk",
                "keywords": ["disk", "ssd", "nvme", "read", "write", "hårddisk"],
                "action": () => {
                    return root.speedtest("disk");
                }
            }]
        }]
    }]

    // Lets the nested modules update their state before the menu shows.
    function refresh() {
        [captureModule, toggleModule, notificationModule].forEach((module) => {
            if (typeof module.refresh === "function")
                module.refresh();

        });
    }

    // Runs a speed test in a terminal ("network" or "disk").
    function speedtest(kind) {
        Quickshell.execDetached([root.terminal, "--title", "Speedtest", "-e", root.speedtestScript, kind]);
    }

    // Reopens the Control Menu at a route (Left in a window), e.g. "trigger.system-tools".
    function openControlMenu(route) {
        Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", route || "trigger"]);
    }

    // Nested modules use Trigger's color, not their own.
    Capture {
        id: captureModule

        tint: root.tint
    }

    Toggle {
        id: toggleModule

        tint: root.tint
    }

    // Notification Center (opens its window).
    NotificationCenter {
        id: notificationModule

        tint: root.tint
    }

    TriggerParts.EmojiWindow {
        id: emojiWindow

        onBackRequested: root.openControlMenu("trigger.text-and-media")
    }

    TriggerParts.TranscodeWindow {
        id: transcodeWindow

        onBackRequested: root.openControlMenu("trigger.text-and-media")
    }

    TriggerParts.QrWindow {
        id: qrWindow

        onBackRequested: root.openControlMenu("trigger.text-and-media")
    }


    TriggerParts.TranslateWindow {
        id: translateWindow

        onBackRequested: root.openControlMenu("trigger.text-and-media")
    }

}
