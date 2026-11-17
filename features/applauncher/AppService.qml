/**
 * AppService.qml
 * ------------------------------------------------------------
 * Application discovery, search and launching service. Reads the real
 * .desktop files through Quickshell's DesktopEntries and skips background
 * programs (NoDisplay=true).
 *
 * RESPONSIBILITY:
 * - Lists installed applications (updates live when apps are installed or removed).
 * - Hides background programs and the apps in state/hidden-apps.json.
 * - Hides/unhides apps from the launcher (toggleHidden) and the "hidden" view (showHidden).
 * - Fuzzy search with ranking, and launching.
 *
 * HOW TO MODIFY:
 * - HIDE AN APP: Ctrl+H in the launcher, or add its desktop ID (file name without
 *   .desktop) to state/hidden-apps.json (a JSON list, edits apply live).
 * - Change search ranking: update scoreMatch().
 * - Change the maximum number of results: update maxResults.
 * - Change the fallback icon: update fallbackIcon.
 *
 * NOTE:
 * - DesktopEntries reads ~/.local/share/applications before /usr/share/applications,
 *   so a file in the local folder still replaces the system one with the same name.
 * - Hidden=true entries are already left out by Quickshell.
 */

import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Desktop IDs hidden by the user, read from state/hidden-apps.json
    property var hiddenApps: []
    // true = list only the hidden apps (so they can be unhidden)
    property bool showHidden: false
    readonly property string hiddenFilePath: Qt.resolvedUrl("../../state/hidden-apps.json").toString().replace("file://", "")
    // Shown when an app has no icon or its icon isn't in the icon theme
    property string fallbackIcon: "application-x-executable"
    // Listed applications as plain objects: id, name, keywords, icon, entry
    readonly property var applications: DesktopEntries.applications.values.filter(function(entry) {
        return !entry.noDisplay && root.hiddenApps.includes(entry.id) === root.showHidden;
    }).map(function(entry) {
        return {
            "id": entry.id,
            "name": entry.name,
            "keywords": entry.keywords.join(" ") + " " + entry.genericName,
            "icon": root.iconSource(entry.icon),
            "entry": entry
        };
    })
    // Applications matching the current search.
    property var results: []
    // Current search query.
    property string query: ""
    // Maximum number of displayed results.
    property int maxResults: 20
    // Kept for AppLauncher; DesktopEntries loads instantly, so these stay false/empty
    property bool loading: false
    property string error: ""
    // The hidden list on disk; a missing file just means nothing is hidden
    property FileView hiddenFile

    // Hides a visible app or unhides a hidden one, and saves the list.
    function toggleHidden(application) {
        if (!application)
            return ;

        const list = root.hiddenApps.includes(application.id) ? root.hiddenApps.filter((id) => {
            return id !== application.id;
        }) : root.hiddenApps.concat([application.id]);
        root.hiddenApps = list.sort();
        hiddenFile.setText(JSON.stringify(root.hiddenApps, null, 2) + "\n");
    }

    // Reads the hidden list, ignoring anything that isn't a list of strings.
    function readHidden() {
        try {
            const list = JSON.parse(hiddenFile.text());
            root.hiddenApps = Array.isArray(list) ? list.filter((id) => {
                return typeof id === "string";
            }) : [];
        } catch (error) {
            console.warn("AppService: state/hidden-apps.json is not valid JSON:", error);
        }
    }

    // Absolute paths are used as-is; names go through the icon theme
    function iconSource(icon) {
        if (!icon)
            return Quickshell.iconPath(root.fallbackIcon);

        if (icon.startsWith("/"))
            return "file://" + icon;

        return Quickshell.iconPath(icon, root.fallbackIcon);
    }

    // Normalizes text for case-insensitive matching.
    function normalize(text) {
        return String(text || "").toLowerCase().trim();
    }

    // Calculates a fuzzy subsequence match score.
    // Returns -1 when the query cannot be matched.
    function fuzzyScore(text, searchText) {
        let position = 0;
        let score = 0;
        let previous = -2;
        for (let i = 0; i < searchText.length; i++) {
            const index = text.indexOf(searchText[i], position);
            if (index === -1)
                return -1;

            // Reward consecutive matching characters.
            if (index === previous + 1)
                score += 8;

            // Reward matches at word boundaries.
            if (index === 0 || " -_.".includes(text[index - 1]))
                score += 12;

            // Prefer earlier matches.
            score += Math.max(0, 10 - index);
            previous = index;
            position = index + 1;
        }
        // Prefer shorter names when scores are similar.
        return score - Math.max(0, text.length - searchText.length);
    }

    // Ranks exact, prefix, substring and fuzzy matches.
    function scoreMatch(application, searchText) {
        const name = normalize(application.name);
        const keywords = normalize(application.keywords);
        if (searchText === "")
            return 0;

        if (name === searchText)
            return 10000;

        if (name.startsWith(searchText))
            return 8000 - name.length;

        const substringIndex = name.indexOf(searchText);
        if (substringIndex !== -1)
            return 6000 - substringIndex * 10 - name.length;

        const nameScore = fuzzyScore(name, searchText);
        const keywordScore = fuzzyScore(keywords, searchText);
        if (nameScore === -1 && keywordScore === -1)
            return -1;

        // Name matches have priority over keyword matches.
        return Math.max(nameScore === -1 ? -1 : 2000 + nameScore, keywordScore === -1 ? -1 : 1000 + keywordScore);
    }

    // Filters and sorts applications by relevance.
    function search() {
        const searchText = normalize(root.query);
        const matches = [];
        for (const application of root.applications || []) {
            const score = scoreMatch(application, searchText);
            if (score < 0)
                continue;

            matches.push({
                "application": application,
                "score": score
            });
        }
        matches.sort(function(a, b) {
            if (a.score !== b.score)
                return b.score - a.score;

            return a.application.name.localeCompare(b.application.name);
        });
        root.results = matches.slice(0, root.maxResults).map(function(item) {
            return item.application;
        });
    }

    // Called by AppLauncher on open; the list itself updates on its own
    function refresh() {
        search();
    }

    // Launches an application the way its .desktop file says.
    function launch(application) {
        // Terminal apps (Terminal=true, e.g. Neovim) need a terminal to run in
        if (application && application.entry)
            if (application.entry.runInTerminal)
            Quickshell.execDetached(["kitty", "-e"].concat(application.entry.command));
        else
            application.entry.execute();;

    }

    // Refreshes search results whenever the query or the app list changes.
    onQueryChanged: search()
    onApplicationsChanged: search()
    onMaxResultsChanged: search()
    onHiddenAppsChanged: search()
    onShowHiddenChanged: search()
    Component.onCompleted: search()

    hiddenFile: FileView {
        path: root.hiddenFilePath
        watchChanges: true
        atomicWrites: false
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readHidden()
        onLoadFailed: root.hiddenApps = []
    }

}
