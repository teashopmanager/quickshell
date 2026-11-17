/**
 * EditorService.qml
 * ------------------------------------------------------------
 * Opens files in the preferred text editor, websites in the preferred browser
 * and folders in the file manager. Shared by every part of the shell that
 * opens files or links.
 *
 * HOW TO MODIFY:
 * - Change editorCommand to use another editor,
 *   e.g. ["code", "--new-window"].
 * - Change browserCommand to use a specific browser,
 *   e.g. ["firefox", "--new-tab"] or ["chromium"].
 * - Change folderCommand to use a specific file manager,
 *   e.g. ["dolphin"] or ["nautilus"].
 *
 * NOTE:
 * - The file path or URL is appended to the command.
 * - Terminal editors such as nvim need a terminal (kitty -e).
 * - xdg-open uses the default browser (and file manager) set in
 *   your system (Control Menu › Setup › System › Default apps).
 * - Addresses without a scheme get https:// added,
 *   so "wiki.hypr.land" works as well as a full URL.
 * - startDetached() keeps the program running independently
 *   of Quickshell.
 * - This service contains no visual interface.
 */

import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    // Command used to open files. The path is added last.
    property var editorCommand: ["code", "--new-window"]
    // Command used to open websites. The URL is added last.
    property var browserCommand: ["xdg-open"]
    // Command used to open folders. The folder is added last.
    property var folderCommand: ["xdg-open"]

    // Opens a file in the editor.
    function openFile(path) {
        editorProcess.command = root.editorCommand.concat([path]);
        editorProcess.startDetached();
    }

    // Opens a website in the browser.
    function openUrl(url) {
        const address = String(url || "").trim();
        if (address === "")
            return ;

        // Adds https:// when the address has no scheme, e.g. "wiki.hypr.land".
        const hasScheme = /^[a-z][a-z0-9+.-]*:\/\//i.test(address) || /^(mailto|tel):/i.test(address);
        const fullUrl = hasScheme ? address : "https://" + address;
        browserProcess.command = root.browserCommand.concat([fullUrl]);
        browserProcess.startDetached();
    }

    // Opens a folder in the file manager.
    // "~" and "~/Downloads" work as well as full paths.
    function openFolder(path) {
        let folder = String(path || "").trim();
        if (folder === "")
            folder = "~";

        // Expands ~ to the home folder, e.g. "~/Videos" → "/home/you/Videos".
        if (folder === "~" || folder.startsWith("~/"))
            folder = Quickshell.env("HOME") + folder.slice(1);

        folderProcess.command = root.folderCommand.concat([folder]);
        folderProcess.startDetached();
    }

    // Starts the editor.
    Process {
        id: editorProcess
    }

    // Starts the browser.
    Process {
        id: browserProcess
    }

    // Starts the file manager.
    Process {
        id: folderProcess
    }

}
