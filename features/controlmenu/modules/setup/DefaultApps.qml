/**
 * DefaultApps.qml
 * ------------------------------------------------------------
 * Submenu inside Setup: which app opens links and files (Setup › System ›
 * Default apps).
 *
 * HOW TO MODIFY:
 * - Change the categories in CATEGORIES in defaultapps/defaultapps.py.
 *
 * NOTE:
 * - Uses xdg-mime, the setting every program reads.
 * - refresh() is called by Setup before the Control Menu opens.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root

    readonly property string script: Qt.resolvedUrl("defaultapps/defaultapps.py").toString().replace("file://", "")
    // From defaultapps.py status: [{id, label, icon, current, currentName, candidates}]
    property var categories: []

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F0BB8}"
    // Main text of the entry and the submenu title.
    property string label: "Default apps"
    // Secondary text below the label.
    property string description: "Browser, file manager, viewers and editor"
    // Extra words that make the entry show up in search.
    property var keywords: ["default", "apps", "browser", "open with", "mime", "xdg", "standard", "program"]
    // One submenu per category, listing the apps that can do it.
    property var rows: root.categories.map((category) => {
        const apps = category.candidates.map((app) => {
            return {
                "icon": category.icon,
                "label": app.name,
                "description": app.desktop,
                "keywords": [app.desktop],
                "checked": app.desktop === category.current,
                "keepOpen": true,
                "action": () => {
                    return root.set(category.id, app.desktop);
                }
            };
        });
        return {
            "icon": category.icon,
            "label": category.label,
            "description": category.currentName !== "" ? category.currentName : "Not set",
            "keywords": [category.id].concat(category.mimes),
            "rows": apps.length > 0 ? apps : [{
                "icon": category.icon,
                "label": "No apps found",
                "description": "Install an app that can open these files",
                "keywords": [],
                "keepOpen": true,
                "action": () => {
                }
            }]
        };
    })

    function refresh() {
        if (!statusProcess.running)
            statusProcess.running = true;

    }

    function set(categoryId, desktop) {
        setProcess.command = ["python3", root.script, "set", categoryId, desktop];
        setProcess.running = true;
    }

    function read(text) {
        try {
            root.categories = JSON.parse(text);
        } catch (error) {
            console.warn("DefaultApps: could not read defaultapps.py output:", error);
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
                    Quickshell.execDetached(["notify-send", "-a", "Default apps", "Could not set the app", text.trim()]);

            }
        }
    }

}
