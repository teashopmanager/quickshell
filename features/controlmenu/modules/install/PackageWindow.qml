/**
 * PackageWindow.qml
 * ------------------------------------------------------------
 * Searchable package list, opened from Control Menu › Install and Control Menu
 * › Remove.
 *
 * RESPONSIBILITY:
 * - mode "install": lists every package from the official repos
 *   ("repo") or the AUR ("aur"), like Omarchy's fzf installer,
 *   and marks the installed ones.
 * - mode "remove": lists the installed repo or AUR packages, or
 *   the web apps ("webapp") made by Install › Web App.
 * - Shows the selected item's details below the list.
 * - Installs or removes in the background, shows the progress
 *   and updates the list when done. The window stays open.
 *
 * KEYS:
 * - Type                          Search
 * - Up / Down, Ctrl+P / Ctrl+N    Select a package
 * - Page Up / Page Down           Jump ten rows
 * - Tab                           Mark / unmark for installing
 * - Enter                         Install / remove the marked
 *                                 items, or the selected one
 * - Left (empty search)           Back to the Control Menu
 * - Esc                           Close
 *
 * HOW TO MODIFY:
 * - Change the window size under "popups" › "packages" in
 *   state/appearance.json.
 * - Change maxResults to show more or fewer rows.
 * - Change the commands in install.sh.
 *
 * NOTE:
 * - In install mode the package list loads once and is kept;
 *   the installed list is read again on every open.
 * - In remove mode the list is read again on every open.
 * - Web apps are removed without a terminal and without asking.
 * - Details load when the selection rests for a moment and are
 *   cached per package.
 * - Background work needs pacman without a password
 *   (/etc/sudoers.d/10-pacman). Without it install.sh opens a
 *   terminal instead and this window closes.
 * - In remove mode the details show "Removes": every package
 *   that pacman -Rns will remove, dependencies included.
 * - Closing the window does not stop a running job; a
 *   notification is shown when it finishes.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Scope {
    id: root

    // "repo" for pacman, "aur" for the AUR, "webapp" for web apps.
    property string source: "repo"
    // "install" or "remove".
    property string mode: "install"
    readonly property bool removing: root.mode === "remove"
    // Header, depending on mode and source.
    readonly property string title: {
        const verb = root.removing ? "Remove" : "Install";
        if (root.source === "webapp")
            return "󰖟  " + verb + " Web App";

        if (root.source === "aur")
            return "󰣇  " + verb + (root.removing ? " AUR Package" : " from AUR");

        return "󰏓  " + verb + " Package";
    }
    // What the list holds, for the placeholder and empty state.
    readonly property string itemName: root.source === "webapp" ? "web apps" : root.removing ? "installed packages" : "packages"
    // Most rows shown at once; the count still covers all matches.
    property int maxResults: 300
    // Path to the backend script next to this file.
    readonly property string scriptPath: Qt.resolvedUrl("install.sh").toString().replace(/^file:\/\//, "")
    // Window size from state/appearance.json (popups.packages).
    readonly property int windowWidth: Style.WindowSizes.size("packages", "width", 900)
    readonly property int windowHeight: Style.WindowSizes.size("packages", "height", 760)
    // Every package name, and the installed ones as a lookup table.
    property var packages: []
    property var installed: ({
    })
    // Loading and error state for the package list.
    property bool loading: false
    property string error: ""
    // Current search, its matches and the number of matches.
    property string query: ""
    property var results: []
    property int matchCount: 0
    // Selected row and the packages marked with Tab.
    property int selectedIndex: 0
    property var marked: []
    // Progress or result of the last action, shown in the header.
    property string message: ""
    property bool failed: false
    // True while an install or removal is running.
    readonly property bool busy: actionProcess.running
    // Details of the selected package, as [{ key, value }].
    property var details: []
    property bool detailsLoading: false
    property var detailsCache: ({
    })
    // Name of the selected package, or "".
    readonly property string selectedName: root.results[root.selectedIndex] || ""

    // Emitted when the user wants to go back to the Control Menu.
    signal backRequested()

    // Opens the window and loads the lists.
    function open() {
        root.query = "";
        root.selectedIndex = 0;
        root.marked = [];
        searchField.clear();
        root.message = "";
        if (!root.removing)
            installedProcess.running = true;

        // Remove mode always reads the list again, since it changes.
        if (root.removing || root.packages.length === 0)
            root.reloadList();
        else
            root.filter();
        popup.open();
        searchField.focusInput();
    }

    // Closes the window.
    function close() {
        popup.close();
    }

    // Arguments for install.sh that list the items.
    function listArguments() {
        if (root.source === "webapp")
            return ["webapps"];

        return root.removing ? ["list-installed", root.source] : ["list", root.source];
    }

    // Arguments for install.sh that show one item's details.
    function infoArguments(name) {
        if (root.source === "webapp")
            return ["webapp-info", name];

        return root.removing ? ["local-info", name] : ["info", root.source, name];
    }

    // Reads the list of items again.
    function reloadList() {
        if (listProcess.running)
            return ;

        root.loading = true;
        root.error = "";
        root.detailsCache = {
        };
        listProcess.command = ["bash", root.scriptPath].concat(root.listArguments());
        listProcess.running = true;
    }

    // Closes the window and asks to return to the Control Menu.
    function goBack() {
        root.close();
        root.backRequested();
    }

    // Finds the matching packages: names starting with the search
    // first, then names containing it, both in alphabetical order.
    function filter() {
        const text = root.query.trim().toLowerCase();
        let matches = root.packages;
        if (text !== "") {
            const starts = [];
            const contains = [];
            for (const name of root.packages) {
                const index = name.toLowerCase().indexOf(text);
                if (index === 0)
                    starts.push(name);
                else if (index > 0)
                    contains.push(name);
            }
            matches = starts.concat(contains);
        }
        root.matchCount = matches.length;
        root.results = matches.slice(0, root.maxResults);
        root.selectedIndex = 0;
        packageList.positionViewAtBeginning();
        root.requestDetails();
    }

    // Moves the selection without wrapping around.
    function moveSelection(direction) {
        if (root.results.length === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(root.selectedIndex + direction, root.results.length - 1));
        packageList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        root.requestDetails();
    }

    // Marks or unmarks the selected package, then moves down.
    function toggleMark() {
        const name = root.selectedName;
        if (name === "")
            return ;

        const index = root.marked.indexOf(name);
        root.marked = index === -1 ? root.marked.concat([name]) : root.marked.filter((item) => {
            return item !== name;
        });
        root.moveSelection(1);
    }

    // Installs or removes the marked items, or the selected one,
    // in the background. The window stays open.
    function runAction() {
        const names = root.marked.length > 0 ? root.marked : (root.selectedName !== "" ? [root.selectedName] : []);
        if (names.length === 0)
            return ;

        if (root.busy) {
            root.message = "Wait until the current job is done";
            return ;
        }
        const verb = root.removing ? "Removing " : "Installing ";
        let args;
        if (root.source === "webapp")
            args = ["webapp-remove"].concat(names);
        else
            args = [root.removing ? "remove" : "install", root.source].concat(names);
        actionProcess.names = names;
        actionProcess.lastError = "";
        root.failed = false;
        root.message = verb + names.join(", ") + "...";
        root.marked = [];
        actionProcess.command = ["bash", root.scriptPath].concat(args);
        actionProcess.running = true;
    }

    // Updates the window after an install or removal.
    function finishAction(code) {
        const names = actionProcess.names.join(", ");
        if (code === 3) {
            // install.sh opened a terminal because a password is needed.
            root.close();
            return ;
        }
        root.failed = code !== 0;
        if (root.failed)
            root.message = actionProcess.lastError !== "" ? actionProcess.lastError : "Failed: " + names;
        else
            root.message = (root.removing ? "Removed " : "Installed ") + names;
        root.detailsCache = {
        };
        if (root.removing)
            root.reloadList();
        else
            installedProcess.running = true;
        root.requestDetails();
    }

    // Loads details after the selection has rested briefly.
    function requestDetails() {
        detailsTimer.restart();
    }

    // Shows cached details or starts loading them.
    function loadDetails() {
        const name = root.selectedName;
        if (name === "") {
            root.details = [];
            return ;
        }
        if (root.detailsCache[name]) {
            root.details = root.detailsCache[name];
            return ;
        }
        root.detailsLoading = true;
        // One lookup at a time; the newest selection loads when it finishes.
        if (infoProcess.running)
            return ;

        infoProcess.packageName = name;
        infoProcess.command = ["bash", root.scriptPath].concat(root.infoArguments(name));
        infoProcess.running = true;
    }

    // Turns "Key   : Value" lines into rows; indented lines continue
    // the previous value.
    function parseDetails(text) {
        const rows = [];
        for (const line of text.split("\n")) {
            const match = line.match(/^(\S[^:]*?)\s+:\s?(.*)$/);
            if (match)
                rows.push({
                "key": match[1].trim(),
                "value": match[2].trim()
            });
            else if (rows.length > 0 && line.trim() !== "")
                rows[rows.length - 1].value += "  " + line.trim();
        }
        return rows;
    }

    // Searches again shortly after typing stops.
    onQueryChanged: filterTimer.restart()

    Timer {
        id: filterTimer

        interval: 120
        onTriggered: root.filter()
    }

    Timer {
        id: detailsTimer

        interval: 150
        onTriggered: root.loadDetails()
    }

    // Reads every package name.
    Process {
        id: listProcess

        onExited: (code) => {
            root.loading = false;
            if (code !== 0 && root.error === "")
                root.error = "Could not list packages";

        }

        stdout: StdioCollector {
            onStreamFinished: {
                root.packages = this.text.split("\n").filter((line) => {
                    return line !== "";
                });
                root.filter();
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() !== "")
                    root.error = this.text.trim().split("\n")[0];

            }
        }

    }

    // Reads the installed package names.
    Process {
        id: installedProcess

        command: ["bash", root.scriptPath, "installed"]

        stdout: StdioCollector {
            onStreamFinished: {
                const table = {
                };
                for (const name of this.text.split("\n")) {
                    if (name !== "")
                        table[name] = true;

                }
                root.installed = table;
            }
        }

    }

    // Reads the details of one package.
    Process {
        id: infoProcess

        property string packageName: ""

        stdout: StdioCollector {
            onStreamFinished: {
                const rows = root.parseDetails(this.text);
                const cache = Object.assign({
                }, root.detailsCache);
                cache[infoProcess.packageName] = rows;
                root.detailsCache = cache;
                root.detailsLoading = false;
                if (infoProcess.packageName === root.selectedName)
                    root.details = rows;
                else
                    Qt.callLater(root.loadDetails);
            }
        }

    }

    // Installs or removes in the background and reports progress.
    Process {
        id: actionProcess

        property var names: []
        property string lastError: ""

        onExited: (code) => {
            return root.finishAction(code);
        }

        // Shows the latest output line as progress.
        stdout: SplitParser {
            onRead: (line) => {
                if (line.trim() !== "")
                    root.message = line.trim();

            }
        }

        // Keeps the latest error line for the result.
        stderr: SplitParser {
            onRead: (line) => {
                if (line.trim() !== "")
                    actionProcess.lastError = line.trim();

            }
        }

    }

    // Shared centered popup window.
    Common.CenteredPopup {
        id: popup

        contentWidth: root.windowWidth
        contentHeight: root.windowHeight

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingSm

            // Title and loading state.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    text: root.title
                    font.pixelSize: Style.Theme.fontLarge
                    font.bold: true
                    wrapMode: Text.NoWrap
                }

                Common.CustomText {
                    Layout.maximumWidth: Math.round(root.windowWidth * 0.6)
                    text: root.loading ? "Loading " + root.itemName + "..." : root.busy || root.message !== "" ? (root.busy ? "󰔟  " : "") + root.message : root.marked.length > 0 ? root.marked.length + " marked" : ""
                    variant: "secondary"
                    color: root.failed ? Style.Theme.error : root.busy || root.marked.length > 0 || root.message !== "" ? Style.Theme.accent : Style.Theme.textSecondary
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

            }

            // Package list, like fzf.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 120

                ListView {
                    id: packageList

                    anchors.fill: parent
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: popup.windowActive ? root.results : []

                    delegate: Common.SelectableItem {
                        id: row

                        required property string modelData
                        required property int index
                        readonly property bool isMarked: root.marked.indexOf(modelData) !== -1
                        readonly property bool isInstalled: root.installed[modelData] === true

                        width: packageList.width
                        implicitHeight: Style.Theme.fontMedium + Style.Theme.spacingSm * 2
                        selected: index === root.selectedIndex
                        onPointerEntered: {
                            root.selectedIndex = index;
                            root.requestDetails();
                        }
                        onClicked: root.toggleMark()

                        // Accent bar on the selected row, like fzf's cursor.
                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: 3
                            color: Style.Theme.accent
                            visible: row.selected
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Style.Theme.spacingMd
                            anchors.rightMargin: Style.Theme.spacingMd
                            spacing: Style.Theme.spacingSm

                            Common.CustomText {
                                text: row.isMarked ? "󰄲" : " "
                                color: Style.Theme.accent
                                wrapMode: Text.NoWrap
                            }

                            Common.CustomText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: row.modelData
                                textFormat: Text.PlainText
                                font.bold: row.selected
                                color: row.selected ? Style.Theme.textPrimary : Style.Theme.textSecondary
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                            }

                            Common.CustomText {
                                text: "installed"
                                variant: "caption"
                                color: Style.Theme.accent
                                visible: row.isInstalled && !root.removing
                                wrapMode: Text.NoWrap
                            }

                        }

                    }

                }

                Common.CustomText {
                    anchors.centerIn: parent
                    text: root.loading ? "Loading " + root.itemName + "..." : root.error !== "" ? root.error : "No " + root.itemName + " found"
                    variant: "secondary"
                    visible: root.loading || root.error !== "" || root.results.length === 0
                }

            }

            // Match count and divider, like fzf's "shown/total (marked)".
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    text: root.matchCount + "/" + root.packages.length + " (" + root.marked.length + ")" + (root.matchCount > root.results.length ? "  · first " + root.results.length + " shown" : "")
                    variant: "caption"
                    color: Style.Theme.accent
                    wrapMode: Text.NoWrap
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Style.Theme.border
                }

            }

            // Search field with list navigation and installer keys.
            Common.SearchField {
                id: searchField

                Layout.fillWidth: true
                icon: "󰍉"
                placeholder: "Search " + (root.source === "aur" && !root.removing ? "the AUR" : root.itemName) + "..."
                onTextEdited: root.query = searchField.text
                onMoveRequested: (direction) => {
                    return root.moveSelection(direction);
                }
                onAccepted: root.runAction()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    if (event.key === Qt.Key_Tab) {
                        root.toggleMark();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageDown) {
                        root.moveSelection(10);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_PageUp) {
                        root.moveSelection(-10);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Left && searchField.text === "") {
                        root.goBack();
                        event.accepted = true;
                    }
                }
            }

            // Details of the selected package, like fzf's preview.
            Common.Card {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(root.windowHeight * 0.42)
                outlined: true
                clickable: false

                Common.CustomFlickable {
                    id: detailsFlick

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingMd
                    clip: true
                    contentWidth: width
                    contentHeight: detailsColumn.implicitHeight

                    // Two aligned columns: key and value, like pacman -Si.
                    ColumnLayout {
                        id: detailsColumn

                        width: detailsFlick.width
                        spacing: 2

                        Repeater {
                            model: popup.windowActive ? root.details : []

                            delegate: RowLayout {
                                required property var modelData

                                Layout.fillWidth: true
                                spacing: Style.Theme.spacingSm

                                Common.CustomText {
                                    Layout.preferredWidth: Math.round(detailsColumn.width * 0.3)
                                    Layout.alignment: Qt.AlignTop
                                    text: modelData.key
                                    textFormat: Text.PlainText
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideRight
                                }

                                Common.CustomText {
                                    Layout.alignment: Qt.AlignTop
                                    text: ":"
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.NoWrap
                                }

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: modelData.value
                                    textFormat: Text.PlainText
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.WrapAnywhere
                                }

                            }

                        }

                    }

                }

                Common.CustomText {
                    anchors.centerIn: parent
                    text: root.detailsLoading ? "Loading details..." : root.results.length === 0 ? "" : "Select an item"
                    variant: "secondary"
                    visible: root.details.length === 0
                }

            }

            // Keyboard shortcut hints.
            Common.KeyHints {
                Layout.fillWidth: true
                leftText: "↑↓ Select  ·  Tab Mark  ·  ← Back"
                rightText: (root.busy ? "Working..." : "Enter " + (root.removing ? "Remove" : "Install") + (root.marked.length > 0 ? " " + root.marked.length : "")) + "  ·  Esc Close"
            }

        }

    }

}
