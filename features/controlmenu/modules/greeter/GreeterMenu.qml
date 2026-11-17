/**
 * GreeterMenu.qml
 * ------------------------------------------------------------
 * Control Menu module inside Style: the look of the login screen (greeter)
 * and the lock screen (Style › Greeter).
 *
 * RESPONSIBILITY:
 * - One submenu per style (login/Styles.js): Preview and Use this style;
 *   the style in use is marked with ✓.
 * - Sync now: copies the greeter to /etc/greetd again.
 *
 * HOW TO MODIFY:
 * - ADD A STYLE: see login/Styles.js.
 * - Change the terminal that runs the sync with terminal.
 *
 * NOTE:
 * - Saved as "greeter": { "style" } in state/appearance.json. The lock screen
 *   follows at once; the greeter after a sync, which runs (in a terminal, it
 *   asks for your password) only when you pick a style, never for a preview.
 * - The background is your wallpaper (Style › Background) for the lock
 *   screen and, after the first sync, for the greeter too, without new syncs.
 * - A preview runs "sync-greeter.sh --preview <style>": the same
 *   greeter the sync would install, built in /tmp and run in test mode. Esc or
 *   "Close test" ends it and the menu opens again where you were.
 * - Routes: style.greeter, style.greeter.<style>.preview, style.greeter.sync-now
 */

import "../../../../appearance" as Shell
import "../../../../login/Styles.js" as Styles
import QtQuick
import Quickshell

Scope {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string config: root.home + "/.config/quickshell"
    // Terminal for the sync (must understand "--title" and "-e command").
    readonly property string terminal: "kitty"
    readonly property var settings: Shell.Appearance.data?.greeter ?? ({
    })
    readonly property var current: Styles.find(root.settings.style ?? "")

    // Glyph shown in the entry's icon box.
    property string icon: "\u{F0341}"
    // Main text of the entry and the submenu title.
    property string label: "Greeter"
    // Secondary text below the label.
    property string description: "Login and lock screen  ·  " + root.current.label
    // Extra words that make the entry show up in search.
    property var keywords: ["greeter", "login", "lock", "greetd", "inloggning", "låsskärm"]
    // One submenu per style, then Sync now.
    property var rows: Styles.list.map((style) => {
        return {
            "icon": style.icon,
            "label": style.label,
            "description": style.description,
            "keywords": ["greeter", style.id],
            "current": style.id === root.current.id,
            "searchable": false,
            "rows": [{
                "icon": "\u{F0208}",
                "label": "Preview",
                "description": "Show " + style.label + " now, without changing anything",
                "keywords": ["preview", "test"],
                "action": () => {
                    return root.preview(style.id, "style.greeter." + root.routeName(style.label));
                }
            }, {
                "icon": "\u{F012C}",
                "label": "Use this style",
                "description": style.id === root.current.id ? "In use; picking it again syncs the greeter" : "For the login and lock screen (syncs the greeter)",
                "keywords": ["use", "apply", "choose"],
                "action": () => {
                    return root.choose(style.id);
                }
            }]
        };
    }).concat([{
        "icon": "\u{F04E6}",
        "label": "Sync now",
        "description": "Copy the greeter to /etc/greetd again (asks for your password)",
        "keywords": ["sync", "greetd", "install"],
        "action": () => {
            return root.sync();
        }
    }])

    // "Big clock" -> "big-clock", like ControlMenuService.routeName().
    function routeName(label) {
        return String(label).trim().toLowerCase().replace(/\s+/g, "-");
    }

    // Shows a style in greeter test mode (with your wallpaper), then opens the
    // menu at route again. Nothing is synced.
    function preview(styleId, route) {
        const script = '"$1" --preview "$2"; qs ipc -p "$HOME/.config/quickshell" call controlmenu openAt "$3"';
        Quickshell.execDetached(["sh", "-c", script, "preview", root.config + "/scripts/sync-greeter.sh", styleId, route]);
    }

    // Saves the style and syncs the greeter.
    function choose(styleId) {
        Shell.Appearance.setValue("greeter", "style", styleId);
        root.sync();
    }

    // Runs scripts/sync-greeter.sh in a terminal, so sudo can ask for the password.
    function sync() {
        // The short sleep lets appearance.json be saved before the script reads it.
        const script = 'sleep 0.5; "$1"; echo; read -rp "Press Enter to close" _';
        Quickshell.execDetached([root.terminal, "--title", "Sync greeter", "-e", "bash", "-c", script, "sync", root.config + "/scripts/sync-greeter.sh"]);
    }
}
