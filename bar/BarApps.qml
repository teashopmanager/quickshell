/**
 * BarApps.qml
 * ------------------------------------------------------------
 * Purpose: an app's icon and name from its app id / window class
 * ("kitty", "brave-browser", "org.kde.dolphin"), for the title's and
 * workspaces' variants. Looks the id up among the installed .desktop
 * files (DesktopEntries), so "brave-browser" gets Brave's icon and name.
 *
 * HOW TO MODIFY:
 *   ADD A FIX: an app whose id doesn't match its .desktop file: add
 *              it to "aliases" ("id": "desktop file id").
 *
 * NOTE: unknown apps give "" (icon) and the id itself (name).
 */
import QtQuick
import Quickshell
pragma Singleton

Singleton {
    id: root

    // Ids that don't find their .desktop file by themselves.
    readonly property var aliases: ({
        "code-oss": "code"
    })

    // The DesktopEntry for an app id, or null.
    function entry(appId) {
        if (!appId)
            return null;

        const id = root.aliases[appId] ?? appId;
        try {
            return DesktopEntries.heuristicLookup(id);
        } catch (error) {
            return null;
        }
    }

    // Path to the app's icon, "" when there is none.
    function icon(appId) {
        if (!appId)
            return "";

        const found = root.entry(appId);
        try {
            return Quickshell.iconPath(found?.icon || appId, true) || "";
        } catch (error) {
            return "";
        }
    }

    // The app's name ("Brave"), else the id.
    function name(appId) {
        const found = root.entry(appId);
        return found?.name || appId || "";
    }

}
