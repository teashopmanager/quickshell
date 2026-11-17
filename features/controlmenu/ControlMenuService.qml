pragma Singleton

/**
 * ControlMenuService.qml
 * ------------------------------------------------------------
 * Logic and state for the Control Menu.
 *
 * RESPONSIBILITY:
 * - Owns the list of modules shown in the root menu.
 * - Builds plain entry objects from modules and their rows.
 * - Tracks the open submenus in navStack.
 * - Searches the current menu and everything below it.
 * - Opens, closes and toggles the menu.
 * - Enters submenus and runs actions when entries are activated.
 * - Exposes IPC so Hyprland can control the menu.
 *
 * HOW TO MODIFY:
 * - Add a module:
 * - Create a file in modules/ with a Scope root that defines:
 *     icon        - Unicode or icon-font glyph
 *     image       - optional image path or URL, shown instead of icon
 *     label       - displayed name, also the submenu title
 *     description - secondary text below the label
 *     hint        - optional short text on the right, e.g. a shortcut
 *     checked     - optional true/false, shows an on/off switch
 *     keepOpen    - optional true, runs the action without closing the menu
 *     current     - optional true, marks the active choice with ✓
 *     swatch      - optional color for the icon (e.g. a theme's accent)
 *     tint        - optional theme color name for the icon: "blue", "red",
 *                   "orange", ... Rows in a submenu use their module's tint.
 *     keywords    - extra search words (array of strings)
 *     searchable  - optional false: only found inside its own menu
 *     group       - optional true for a row that only sorts other rows
 *                   (e.g. "Text and media"): it is not a level for search
 *                   depth, and routes look through it
 *     action()    - function called when the entry is opened
 *   or, instead of action():
 *     rows        - array of entries shown as a submenu
 * - Add an instance below with an id, and put the id in modules.
 * - Optionally add refresh(); it is called every time the menu opens.
 * - Change the search behavior:
 * - Modify matchScore() and filteredEntries.
 *
 * NOTE:
 * - An entry with rows and no action is a submenu.
 * - Rows use the same fields as modules and may have rows themselves.
 * - Search reaches searchDepth (2) levels below the current menu; groups
 *   don't count. Search inside a menu to find what lies deeper.
 * - This service contains no visual interface.
 * - Toggle from Hyprland with: qs ipc call controlmenu toggle
 * - Open at a route with:      qs ipc call controlmenu openAt setup.keyboard
 */

import "./modules" as Modules
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Controls whether the menu should be open.
    property bool isOpen: false
    // Current search text.
    property string query: ""
    // Open submenus, from the outermost to the current one.
    property var navStack: []
    // How many levels below the current menu a search reaches
    // (1 = only its own rows, 2 = also their submenus). Groups don't count.
    property int searchDepth: 2

    // The submenu currently shown, or null at the root.
    readonly property var currentMenu: root.navStack.length > 0 ? root.navStack[root.navStack.length - 1] : null
    // Indicates whether the root menu is shown.
    readonly property bool atRoot: root.navStack.length === 0
    // Title of the current menu.
    readonly property string currentTitle: root.currentMenu ? root.currentMenu.label : "Control Menu"
    // Path to the current menu, e.g. "Hyprland".
    readonly property string breadcrumb: root.navStack.map((entry) => {
        return entry.label;
    }).join("  ›  ")

    // ------------------------------------------------------------
    // Modules
    // ------------------------------------------------------------

    Modules.Apps {
        id: appsModule
    }

    Modules.Learn {
        id: learnModule
    }

    Modules.Trigger {
        id: triggerModule
    }

    Modules.Style {
        id: styleModule
    }

    Modules.Install {
        id: installModule
    }

    Modules.Remove {
        id: removeModule
    }

    Modules.Setup {
        id: setupModule
    }

    Modules.About {
        id: aboutModule
    }

    Modules.System {
        id: systemModule
    }

    // All root modules, in display order. Add new modules here.
    readonly property var modules: [appsModule, learnModule, triggerModule, styleModule, installModule, removeModule, setupModule, aboutModule, systemModule]

    // Plain entries for the root menu.
    readonly property var entries: root.modules.map((module) => {
        return root.makeEntry(module, []);
    })
    // Plain entries for the current menu, rebuilt from the root each time
    // so rows that change (themes, toggles) always show their latest state.
    readonly property var currentEntries: root.resolvePath(root.navStack)
    // Entries shown in the list, with a subtitle for each row.
    readonly property var filteredEntries: {
        const search = root.query.trim().toLowerCase();

        // Without a search, show the current menu with descriptions.
        if (search === "")
            return root.currentEntries.map((entry) => {
                return root.withSubtitle(entry, entry.description);
            });

        // With a search, look through the current menu and every submenu below it.
        // Best matches first; equal scores keep their menu order.
        const depth = root.navStack.length;
        return root.descendants(root.currentEntries, 1).map((entry, order) => {
            return {
                "entry": entry,
                "score": root.matchScore(entry, search),
                "order": order
            };
        }).filter((item) => {
            return item.score >= 0;
        }).sort((a, b) => {
            return a.score - b.score || a.order - b.order;
        }).map((item) => {
            const entry = item.entry;
            const path = entry.parents.slice(depth).map((parent) => {
                return parent.label;
            });
            const location = path.join(" › ");
            const subtitle = location === "" ? entry.description : entry.description === "" ? location : location + "  ·  " + entry.description;
            return root.withSubtitle(entry, subtitle);
        });
    }

    // ------------------------------------------------------------
    // Entry helpers
    // ------------------------------------------------------------

    // Builds a plain entry object from a module or a row.
    function makeEntry(source, parents) {
        const rows = source.rows;
        const hasAction = typeof source.action === "function";
        return {
            "icon": source.icon || "",
            "image": source.image ? String(source.image) : "",
            "preview": source.preview === true,
            "hint": source.hint || "",
            "checked": typeof source.checked === "boolean" ? source.checked : null,
            "keepOpen": source.keepOpen === true,
            "current": source.current === true,
            "swatch": source.swatch ? String(source.swatch) : "",
            "searchable": source.searchable !== false,
            // A group only sorts rows (e.g. "Text and media"); it is not a level
            // for search depth or routes.
            "group": source.group === true,
            // Theme color name for the icon; rows use their menu's color.
            "tint": source.tint ? String(source.tint) : parents.length > 0 ? parents[parents.length - 1].tint : "",
            "label": source.label || "",
            "description": source.description || "",
            "keywords": source.keywords || [],
            "source": source,
            "parents": parents,
            "isSubmenu": !hasAction && !!rows && rows.length > 0
        };
    }

    // Returns the entries inside a submenu entry.
    function childrenOf(entry) {
        const rows = entry.source.rows || [];
        const parents = entry.parents.concat([entry]);
        const result = [];
        for (let i = 0; i < rows.length; i++)
            result.push(root.makeEntry(rows[i], parents));
        return result;
    }

    // Follows the labels in a navigation stack from the root and returns
    // the entries of the deepest menu found, built from current data.
    function resolvePath(stack) {
        let list = root.entries;
        for (let i = 0; i < stack.length; i++) {
            const entry = list.find((candidate) => {
                return candidate.label === stack[i].label && candidate.isSubmenu;
            });
            if (!entry)
                break;

            list = root.childrenOf(entry);
        }
        return list;
    }

    // Returns the entries and the ones below them, depth first, at most
    // searchDepth levels down from the current menu (level 1 = its own rows).
    // - Groups (group: true) are not a level: their rows count as the
    //   group's own level, so Trigger › Text and media › Emoji is level 2.
    // - Entries with searchable: false are only found in their own menu,
    //   not when searching from a menu above (e.g. every theme).
    function descendants(list, level) {
        let result = [];
        for (let i = 0; i < list.length; i++) {
            const entry = list[i];
            if (level > 1 && entry.searchable === false)
                continue;

            result.push(entry);
            const next = entry.group ? level : level + 1;
            if (entry.isSubmenu && next <= root.searchDepth)
                result = result.concat(root.descendants(root.childrenOf(entry), next));

        }
        return result;
    }

    // Scores how well an entry matches the search text.
    // 0 = label starts with it, 1 = label contains it,
    // 2 = a keyword contains it, 3 = description contains it, -1 = no match.
    function matchScore(entry, search) {
        const label = entry.label.toLowerCase();
        if (label.startsWith(search))
            return 0;

        if (label.includes(search))
            return 1;

        if (entry.keywords.some((keyword) => {
            return keyword.toLowerCase().includes(search);
        }))
            return 2;

        if (entry.description.toLowerCase().includes(search))
            return 3;

        return -1;
    }

    // Copies an entry and adds the text shown below its label.
    function withSubtitle(entry, subtitle) {
        return Object.assign({
        }, entry, {
            "subtitle": subtitle
        });
    }

    // ------------------------------------------------------------
    // Actions
    // ------------------------------------------------------------

    // Opens the root menu with an empty search.
    function open() {
        root.query = "";
        root.navStack = [];
        root.refreshModules();
        root.isOpen = true;
    }

    // Lets modules update their state, e.g. toggles, before showing.
    function refreshModules() {
        root.modules.forEach((module) => {
            if (typeof module.refresh === "function")
                module.refresh();

        });
    }

    // Closes the menu.
    function close() {
        root.isOpen = false;
    }

    // Toggles the menu.
    function toggle() {
        if (root.isOpen)
            root.close();
        else
            root.open();
    }

    // Shows the rows of a submenu entry.
    // Works from search results too, since the entry knows its parents.
    function enter(entry) {
        if (!entry || !entry.isSubmenu)
            return ;

        root.query = "";
        root.navStack = entry.parents.concat([entry]);
    }

    // Goes back one level. Returns false when already at the root.
    function back() {
        if (root.atRoot)
            return false;

        root.query = "";
        root.navStack = root.navStack.slice(0, -1);
        return true;
    }

    // Turns a label into a route segment, e.g. "Window rules" -> "window-rules".
    function routeName(label) {
        return String(label || "").trim().toLowerCase().replace(/\s+/g, "-");
    }

    // Finds the entry for one route segment in a list. Groups (group: true)
    // are see-through: "setup.keyboard" finds Keyboard inside Setup › Input.
    function findRoute(list, name) {
        const direct = list.find((candidate) => {
            return root.routeName(candidate.label) === name;
        });
        if (direct)
            return direct;

        for (const candidate of list) {
            if (candidate.group && candidate.isSubmenu) {
                const inner = root.findRoute(root.childrenOf(candidate), name);
                if (inner)
                    return inner;

            }
        }
        return null;
    }

    // Opens the menu at a route, e.g. "learn" or "setup.keyboard".
    // Segments are separated by dots and match entry labels (see routeName).
    // - Ends at a submenu: the menu opens there.
    // - Ends at a row with an action (e.g. "setup.bluetooth"): the action runs
    //   directly and the menu stays closed, so its window opens right away.
    // - Rows with keepOpen (toggles) open their menu instead, so the switch shows.
    // - Unknown segments stop at the deepest submenu that matched.
    function openAt(route) {
        const segments = String(route || "").toLowerCase().split(".").filter((segment) => {
            return segment !== "";
        });
        let list = root.entries;
        let stack = [];
        for (let i = 0; i < segments.length; i++) {
            const entry = root.findRoute(list, segments[i]);
            if (!entry)
                break;

            if (!entry.isSubmenu) {
                const isLast = i === segments.length - 1;
                if (isLast && typeof entry.source.action === "function" && !entry.keepOpen) {
                    root.close();
                    entry.source.action();
                    return ;
                }
                break;
            }
            stack = entry.parents.concat([entry]);
            list = root.childrenOf(entry);
        }
        root.open();
        root.navStack = stack;
    }

    // Enters a submenu, or runs the entry's action.
    // The menu closes first unless the entry has keepOpen.
    function activate(entry) {
        if (!entry)
            return ;

        if (entry.isSubmenu) {
            root.enter(entry);
            return ;
        }
        if (typeof entry.source.action === "function") {
            if (!entry.keepOpen)
                root.close();

            entry.source.action();
        }
    }

    // External menu controls.
    IpcHandler {
        target: "controlmenu"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }

        // Opens at a route, e.g. qs ipc call controlmenu openAt setup.bluetooth
        function openAt(route: string): void {
            root.openAt(route);
        }
    }
}
