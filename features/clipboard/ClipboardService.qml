/**
 * ClipboardService.qml
 * ------------------------------------------------------------
 * Manages clipboard history, searching and clipboard actions. Communicates
 * with clipboard.py through Quickshell processes.
 *
 * HOW TO MODIFY:
 * - Change scriptPath to use another clipboard backend.
 * - Update search() to change search behavior.
 * - Update refresh() to change how history is reloaded.
 * - To extend it:
 *     - Add additional clipboard actions using Process.
 *     - Extend search() to support more advanced matching.
 *
 * NOTE:
 * - Requires Python 3, cliphist and wl-copy.
 * - Requires scripts/clipboard.py.
 * - Contains no visual interface or theme styling.
 * - Clipboard.qml manages keyboard navigation.
 */

import QtQuick
import Quickshell.Io

QtObject {
    id: root

    // Path to the Python clipboard backend.
    readonly property string scriptPath: Qt.resolvedUrl("scripts/clipboard.py").toString().replace("file://", "")
    // All clipboard history entries.
    property var entries: []
    // Entries matching the current search.
    property var results: []
    // Current search query.
    property string query: ""
    // Loading and error states.
    property bool loading: false
    property string error: ""
    // Indicates whether another refresh was requested.
    property bool refreshPending: false
    // Retrieves clipboard history from Python.
    property Process listProcess
    // Copies a previous clipboard entry.
    property Process selectProcess
    // Deletes a clipboard history entry.
    property Process deleteProcess
    // Clears the entire clipboard history.
    property Process clearProcess

    // Normalizes text for case-insensitive searching.
    function normalize(value) {
        return String(value || "").toLowerCase().trim();
    }

    // Filters clipboard entries by their preview text.
    function search() {
        const searchText = normalize(root.query);
        if (searchText === "") {
            root.results = root.entries.slice();
            return ;
        }
        root.results = root.entries.filter(function(entry) {
            return normalize(entry.preview).includes(searchText);
        });
    }

    // Reloads clipboard history.
    function refresh() {
        if (listProcess.running) {
            root.refreshPending = true;
            return ;
        }
        root.loading = true;
        root.error = "";
        listProcess.running = true;
    }

    // Copies an entry back to the Wayland clipboard.
    // Each new selection takes priority over the previous one.
    function select(entry) {
        if (!entry || !entry.key)
            return false;

        root.error = "";
        // Stop the previous process if it is still running.
        if (selectProcess.running)
            selectProcess.running = false;

        // Start copying the latest selected entry.
        selectProcess.command = ["python3", root.scriptPath, "select", entry.key];
        selectProcess.running = true;
        return true;
    }

    // Deletes an entry from clipboard history.
    function remove(entry) {
        if (!entry || !entry.key)
            return ;

        if (deleteProcess.running)
            return ;

        root.error = "";
        deleteProcess.command = ["python3", root.scriptPath, "delete", entry.key];
        deleteProcess.running = true;
    }

    // Clears all clipboard history entries.
    function clearAll() {
        if (clearProcess.running)
            return ;

        root.error = "";
        clearProcess.running = true;
    }

    // Updates search results whenever the query changes.
    onQueryChanged: search()
    onEntriesChanged: search()

    // Process for loading clipboard history.
    listProcess: Process {
        command: ["python3", root.scriptPath, "list"]
        onExited: function(code) {
            root.loading = false;
            if (code !== 0 && root.error === "")
                root.error = "Failed to load clipboard history";

            if (root.refreshPending) {
                root.refreshPending = false;
                root.refresh();
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const response = JSON.parse(text);
                    if (!Array.isArray(response)) {
                        root.error = "Invalid clipboard history";
                        root.entries = [];
                        return ;
                    }
                    root.entries = response;
                } catch (error) {
                    root.error = "Failed to parse clipboard history";
                    root.entries = [];
                    console.warn("ClipboardService:", error);
                }
            }
        }

    }

    // Process for restoring a clipboard entry.
    selectProcess: Process {
        onExited: function(code) {
            if (code !== 0)
                console.warn("ClipboardService: Copy process exited with code:", code);

        }
    }

    // Process for deleting a clipboard entry.
    deleteProcess: Process {
        onExited: function(code) {
            if (code !== 0) {
                root.error = "Failed to delete clipboard entry";
                return ;
            }
            root.refresh();
        }
    }

    // Process for clearing the entire clipboard history.
    clearProcess: Process {
        command: ["python3", root.scriptPath, "clear"]
        onExited: function(code) {
            if (code !== 0) {
                root.error = "Failed to clear clipboard history";
                console.warn("ClipboardService: Clear failed:", code);
                return ;
            }
            // Clear local entries immediately.
            root.entries = [];
            root.results = [];
            // Reload history to synchronize with cliphist.
            root.refresh();
        }
    }

}
