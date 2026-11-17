pragma Singleton
// TerminalStyle.qml
// ------------------------------------------------------------
// The terminal styles, like bar styles. Each style is a FOLDER:
//     terminal/styles/<id>/style.jsonc
// holding only what differs from terminal/styles/_default.jsonc.
//
// A style is the SHAPE of the terminal (padding, cursor, the prompt).
// The COLORS come from the theme: "terminal" in themes/<id>/theme.json.
//
// The chosen style is saved as "style" in state/terminal.json
// (Control Menu › Style › Terminal writes it through Appearance).
// The same file also holds: opacity, fontSize, followFont, contrast.
//
// A style has two halves:
//   1. kitty settings (padding, cursor) - KittyTheme.qml writes them
//   2. the prompt, in ~/.zshrc (the case in qs_theme_prompt)
// KittyTheme.qml writes "# Style: <id>" into the kitty theme file and
// zsh reads it from there, so both halves switch together.
//
// ADD A STYLE:
//   1. cp -r terminal/styles/pill terminal/styles/mine, edit style.jsonc
//   2. Add "mine" to the case in qs_theme_prompt in ~/.zshrc.
//   It shows up in Control Menu › Style › Terminal by itself.
import "../appearance" as ThemeModule
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string stylesDir: Quickshell.env("HOME") + "/.config/quickshell/terminal/styles"
    // Used when terminal.json names no style.
    readonly property string fallbackStyle: "classic"
    // ============================================================
    // STYLE LIST (for the Control Menu)
    // ============================================================
    // Every style id, sorted by "order" and then by label.
    property var order: []
    // id -> that style's settings (merged with the defaults).
    property var presets: ({})
    // ============================================================
    // CHOSEN STYLE AND SETTINGS
    // ============================================================
    // All of state/terminal.json (style, opacity, fontSize, ...).
    property var settings: ({})
    // styles/_default.jsonc and styles/<style>/style.jsonc.
    property var defaults: ({})
    property var chosen: ({})
    readonly property string style: typeof settings.style === "string" && settings.style !== "" ? settings.style : fallbackStyle
    // Every setting of the chosen style: the defaults, then the style.
    readonly property var preset: Object.assign({}, defaults, chosen)

    // Saves the style; kitty and zsh follow within a couple of seconds.
    function setStyle(id) {
        ThemeModule.Appearance.setValue("terminal", "style", id);
    }
    // Reloads the style list (the Style menu calls this on open).
    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;
    }
    // Parses a .jsonc text: full-line // comments are removed first.
    function parse(text, name) {
        try {
            return JSON.parse(String(text || "{}").replace(/^\s*\/\/.*$/gm, ""));
        } catch (error) {
            console.warn("TerminalStyle:", name, "is not valid JSON:", error);
            return null;
        }
    }

    Component.onCompleted: root.refresh()

    // state/terminal.json (its own file since the split of appearance.json).
    FileView {
        id: settingsFile

        path: Quickshell.env("HOME") + "/.config/quickshell/state/terminal.json"
        blockLoading: true
        watchChanges: true
        atomicWrites: false
        printErrors: false
        onLoaded: {
            const data = root.parse(settingsFile.text(), "terminal.json");
            if (data)
                root.settings = data;
        }
        onFileChanged: reload()
        onLoadFailed: (error) => {
            root.settings = {};
        }
    }

    // styles/_default.jsonc
    FileView {
        id: defaultsFile

        path: root.stylesDir + "/_default.jsonc"
        blockLoading: true
        watchChanges: true
        atomicWrites: false
        onLoaded: {
            root.defaults = root.parse(defaultsFile.text(), "styles/_default.jsonc") || {};
            root.refresh();
        }
        onFileChanged: reload()
        onLoadFailed: (error) => {
            console.warn("TerminalStyle: terminal/styles/_default.jsonc is missing");
        }
    }

    // styles/<style>/style.jsonc
    FileView {
        id: chosenFile

        path: root.stylesDir + "/" + root.style + "/style.jsonc"
        blockLoading: true
        watchChanges: true
        atomicWrites: false
        onLoaded: {
            root.chosen = root.parse(chosenFile.text(), "styles/" + root.style + "/style.jsonc") || {};
            root.refresh();
        }
        onFileChanged: reload()
        onLoadFailed: (error) => {
            console.warn("TerminalStyle: no terminal/styles/" + root.style + "/style.jsonc - using the defaults");
            root.chosen = {};
        }
    }

    // Prints one line per style: "<id><TAB><style.jsonc on one line, no comments>".
    Process {
        id: listProcess

        command: ["sh", "-c", "for f in \"$1\"/*/style.jsonc; do [ -f \"$f\" ] || continue; d=${f%/style.jsonc}; printf '%s\\t' \"${d##*/}\"; grep -v '^[[:space:]]*//' \"$f\" | tr '\\n\\t' '  '; echo; done", "sh", root.stylesDir]

        stdout: StdioCollector {
            onStreamFinished: {
                const found = {};
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab <= 0)
                        continue;
                    const id = line.slice(0, tab);
                    const data = root.parse(line.slice(tab + 1), "styles/" + id + "/style.jsonc");
                    if (data)
                        found[id] = Object.assign({}, root.defaults, data);
                }
                root.presets = found;
                root.order = Object.keys(found).sort((a, b) => {
                    return (found[a].order ?? 999) - (found[b].order ?? 999) || String(found[a].label).localeCompare(String(found[b].label));
                });
            }
        }
    }
}
