/**
 * ThemeManager.qml
 * ------------------------------------------------------------
 *     Manages the active color theme across Quickshell.
 *     Every theme is a folder with one entrypoint file:
 *         ~/.config/quickshell/themes/<id>/theme.json
 *     The chosen theme is saved as "theme": "<id>" in
 *     state/appearance.json.
 *
 * Adding a theme:
 *     1. Copy a folder:  cp -r themes/forest themes/my-theme
 *     2. Change name and colors in themes/my-theme/theme.json
 *     It shows up in Control Menu › Style › Theme. Nothing else to edit.
 *
 * Removing a theme:
 *     Delete its folder. If it was active, the fallback colors are used
 *     until you pick another theme.
 *
 * theme.json keys:
 *     name       Shown in the menu (defaults to the folder name)
 *     icon       Glyph in the menu and in the terminal prompt (optional)
 *     iconColor  Color of that glyph in the prompt, e.g. "#88c0d0"
 *                (optional, default the theme's accent)
 *     mode       "dark" or "light"
 *     colors     background, surface, surfaceHover, textPrimary,
 *                textSecondary, accent, border, success, warning, error.
 *                Missing keys fall back to fallbackColors below, so a
 *                theme never breaks.
 *     terminal   The terminal's colors: foreground, background, cursor,
 *                selection, black … white, brightBlack … brightWhite
 *                (see terminal/KittyTheme.qml). Missing ones are built.
 *     extra      More colors for other apps (darkBackground, muted,
 *                orange, ...). Anything you like; read as Theme.extra.x
 *     wallpaper  An image in the theme folder, set when the theme is
 *                picked in the menu (optional)
 *
 * NOTE:
 * - This is a shared singleton used throughout Quickshell.
 * - UI components should use Theme.qml, not this file.
 * - The active theme.json is watched: save it and the shell recolors.
 * - Old display names in appearance.json ("Tokyo Night") still work;
 *   they are turned into folder ids ("tokyo-night") by toId().
 * - Appearance.qml owns appearance.json; this file asks it to save.
 */
import "." as ThemeModule
import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    // Folder that holds one subfolder per theme.
    readonly property string themesDir: Quickshell.env("HOME") + "/.config/quickshell/themes"
    // Used for every color a theme.json leaves out, and when it is missing.
    readonly property var fallbackColors: ({
        "background": "#171d19",
        "surface": "#252e28",
        "surfaceHover": "#344238",
        "textPrimary": "#e8f5eb",
        "textSecondary": "#b3c5b8",
        "accent": "#4ade80",
        "border": "#405246",
        "success": "#4ade80",
        "warning": "#facc15",
        "error": "#f87171"
    })
    // Glyph for themes without "icon" in their theme.json.
    readonly property string fallbackIcon: "󰏘"
    // Defines the fallback theme when no theme is saved.
    readonly property string defaultTheme: toId(ThemeModule.Appearance.defaults.theme)
    // Folder id of the chosen theme, e.g. "tokyo-night".
    readonly property string currentTheme: toId(ThemeModule.Appearance.themeName)
    // The parsed theme.json of the active theme, or null if missing.
    property var current: null
    // Display name of the active theme.
    readonly property string currentName: current ? current.name : currentTheme
    // Provides the color palette for the active theme (read by Theme.qml).
    readonly property var palette: current ? current.colors : fallbackColors
    // Terminal colors of the active theme (read by KittyTheme.qml).
    readonly property var terminal: current ? current.terminal : ({
    })
    // "dark" or "light".
    readonly property string mode: current ? current.mode : "dark"
    // More colors for other apps ("extra" in theme.json).
    readonly property var extra: current ? current.extra : ({
    })
    // Every theme, sorted by name, for the Style menu:
    // [{ id, name, icon, iconColor, mode, colors, terminal, extra, wallpaper, dir }]
    property var themes: []

    // "Tokyo Night" -> "tokyo-night"
    function toId(name) {
        return String(name || "").trim().toLowerCase().replace(/\s+/g, "-");
    }

    // Absolute path of a theme folder.
    function dir(id) {
        return root.themesDir + "/" + id;
    }

    // Checks whether a theme folder with a theme.json exists.
    function exists(id) {
        return root.themes.some((theme) => {
            return theme.id === id;
        });
    }

    // Turns the text of a theme.json into a theme object, or null.
    function parse(id, text) {
        try {
            const data = JSON.parse(text);
            return {
                "id": id,
                "dir": root.dir(id),
                "name": data.name || id,
                "icon": data.icon || root.fallbackIcon,
                "iconColor": typeof data.iconColor === "string" ? data.iconColor : "",
                "mode": data.mode === "light" ? "light" : "dark",
                "colors": Object.assign({
                }, root.fallbackColors, data.colors || {
                }),
                "terminal": data.terminal || {
                },
                "extra": data.extra || data.palette || {
                },
                "wallpaper": data.wallpaper ? root.dir(id) + "/" + data.wallpaper : ""
            };
        } catch (error) {
            console.warn("ThemeManager: themes/" + id + "/theme.json is not valid JSON:", error);
            return null;
        }
    }

    // Validates, activates and saves a theme (id or display name).
    function setTheme(name) {
        const id = toId(name);
        if (id === "" || id === root.currentTheme)
            return ;

        if (root.themes.length > 0 && !exists(id)) {
            console.warn("ThemeManager: Unknown theme:", name);
            return ;
        }
        ThemeModule.Appearance.setValue("", "theme", id);
    }

    // Restores the default theme and saves the selection.
    function resetTheme() {
        setTheme(defaultTheme);
    }

    // Reloads the list of themes (the Style menu calls this on open).
    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;

    }

    Component.onCompleted: root.refresh()

    // The active theme.json. Loaded at once (blockLoading) so the shell
    // starts with the right colors, and reloaded whenever it is saved.
    FileView {
        id: activeFile

        path: root.dir(root.currentTheme) + "/theme.json"
        blockLoading: true
        watchChanges: true
        atomicWrites: false
        onLoaded: {
            root.current = root.parse(root.currentTheme, activeFile.text());
            root.refresh();
        }
        onFileChanged: reload()
        onLoadFailed: (error) => {
            console.warn("ThemeManager: No themes/" + root.currentTheme + "/theme.json - using fallback colors");
            root.current = null;
        }
    }

    // Prints one line per theme: "<id><TAB><theme.json on one line>".
    // JSON strings can't hold raw tabs or newlines, so flattening is safe.
    Process {
        id: listProcess

        command: ["sh", "-c", "for f in \"$1\"/*/theme.json; do [ -f \"$f\" ] || continue; d=${f%/theme.json}; printf '%s\\t' \"${d##*/}\"; tr '\\n\\t' '  ' < \"$f\"; echo; done", "sh", root.themesDir]

        stdout: StdioCollector {
            onStreamFinished: {
                root.themes = text.split("\n").filter((line) => {
                    return line.indexOf("\t") > 0;
                }).map((line) => {
                    const tab = line.indexOf("\t");
                    return root.parse(line.slice(0, tab), line.slice(tab + 1));
                }).filter((theme) => {
                    return theme !== null;
                }).sort((a, b) => {
                    return a.name.localeCompare(b.name);
                });
            }
        }

    }

}
