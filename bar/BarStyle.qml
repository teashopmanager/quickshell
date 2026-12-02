/**
 * BarStyle.qml
 * ------------------------------------------------------------
 * The chosen bar style, ready to use in the bar's files
 * (BarStyle.height, BarStyle.groupStyle, ...). You never need to edit
 * this file to add or change a style.
 * A style is ONE file in styles/:      styles/<id>.jsonc
 * It only holds what differs from styles/_default.jsonc, which lists
 * every setting with its default value and what it does.
 * Full-line // comments are allowed in both.
 * ADD A STYLE:     cp styles/pills.jsonc styles/glass.jsonc and change it.
 *                  It shows up in Control Menu › Style › Bar by itself.
 * CHANGE A STYLE:  edit its file and save; the bar updates live.
 * REMOVE A STYLE:  delete its file.
 *
 * MODULE LOOKS: "look" in a style is how every module is drawn
 * (plain, chip, pill, ...). Each module can have its own look, color
 * and "show" (icon/text), set in edit mode and saved as
 *     "bar": { "modules": { "media": { "look": "chip", "color": "green" } } }
 * in state/bar.json. moduleValue() reads them.
 * ADD A LOOK: add its name to moduleLooks (and lookLabels), then draw it
 * in components/BarModule.qml (search for "LOOKS").
 *
 * BEHAVIOR (Control Menu › Style › Bar › Behavior), in the "bar" group so
 * Saved bars keep it:
 *     "animations": false     every bar animation is instant
 *     "popouts": false        no hover cards (calendar, battery, ...)
 *     "expands": false        no hover sliders / buttons
 *     "hoverHighlight": false no background highlight under the mouse
 *     "popoutDelay": 350      ms over a module before its card opens
 * A module can turn its own card, slide-out, pulse or highlight off in edit mode
 * ("modules": { "clock": { "popout": false } }); "off" here always wins.
 * anim(ms) gives the duration to use, or 0 when animations are off.
 */

// The chosen style is saved as "style" in state/bar.json (the "bar" group)
// (Control Menu › Style › Bar writes it through Appearance).
// Optional in the same group (they win over the style):
//     "position": "left"            top | bottom | left | right
//     "compact": true               icons only (false: icon + text / short value)
//     "height": 30                  thickness of a top/bottom bar (20–48)
//     "width": 40                   thickness of a left/right bar (20–80)
//     "opacity": 0.6                how solid the bar is (0–1)
//     "layout"                      overrides sides of the layout, e.g. an empty "center"
//     "look": "chip"                the look of every module (edit mode › Apply to all)
//     "modules": { "media": {...} } per-module look, color and show (edit mode)
import "../appearance"
import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    // Folder with the style files.
    readonly property string stylesDir: Quickshell.env("HOME") + "/.config/quickshell/bar/styles"
    // Used when bar.json has no style.
    readonly property string fallbackStyle: "classic"
    // ============================================================
    // STYLE LIST (for the Control Menu)
    // ============================================================
    // Every style id, sorted by "order" and then by label.
    property var order: []
    // id -> that style's settings (merged with the defaults).
    property var presets: ({
    })
    // ============================================================
    // CHOSEN STYLE
    // ============================================================
    // state/bar.json, straight from Appearance
    // (updated the moment anything is saved, no file watch of its own).
    readonly property var settings: Appearance.data?.bar ?? ({
    })
    // styles/_default.jsonc and styles/<style>.jsonc.
    property var defaults: ({
    })
    property var chosen: ({
    })
    readonly property string style: typeof settings.style === "string" && settings.style !== "" ? settings.style : fallbackStyle
    // Every setting of the chosen style: the defaults, then the style.
    readonly property var preset: Object.assign({
    }, defaults, chosen)
    // ============================================================
    // POSITION
    // ============================================================
    readonly property var positions: ["top", "bottom", "left", "right"]
    // bar.json > the style's "position" > "top".
    readonly property string position: positions.includes(settings.position) ? settings.position : positions.includes(preset.position) ? preset.position : "top"
    // Left or right: groups and modules are stacked top to bottom.
    readonly property bool vertical: position === "left" || position === "right"
    // Vertical bars only: true = icons only, false = icon with a short value under it.
    readonly property bool compact: typeof settings.compact === "boolean" ? settings.compact : preset.compact ?? false
    // ============================================================
    // BAR
    // ============================================================
    // Thickness of a top/bottom bar.
    readonly property int height: Number.isInteger(settings.height) && settings.height >= 20 && settings.height <= 48 ? settings.height : preset.height ?? 28
    // Thickness of a left/right bar: a bit wider when values show under the icons.
    readonly property int width: Number.isInteger(settings.width) && settings.width >= 20 && settings.width <= 80 ? settings.width : Number.isInteger(preset.width) ? preset.width : height + (compact ? 4 : 14)
    // The bar's size across: height for top/bottom, width for left/right.
    readonly property int thickness: vertical ? width : height
    // "theme" or "transparent" (see styles/_default.jsonc).
    readonly property string background: preset.background === "transparent" ? "transparent" : "theme"
    // How solid the bar is, 0–1: bar.json > the style > -1 (= the theme's).
    readonly property real barOpacity: root.validOpacity(settings.opacity) ? settings.opacity : root.validOpacity(preset.opacity) ? preset.opacity : -1
    // Solid at the screen edge, fading toward the desktop.
    readonly property bool fade: preset.fade ?? false
    readonly property bool floating: preset.floating ?? false
    readonly property bool bottomBorder: preset.bottomBorder ?? false
    readonly property int edgeMargin: preset.edge ?? 6
    // Floating: gap to the screen edge and the bar's corner radius.
    readonly property int floatMargin: floating ? 3 : 0
    readonly property int barRadius: floating ? Theme.radiusLg : 0
    // ============================================================
    // GROUPS
    // ============================================================
    readonly property string groupStyle: preset.groups ?? "none"
    // "theme", "rainbow", "shades" or "palette" (see styles/_default.jsonc).
    // A list of theme color names ("colors": ["blue", "green"]) is "palette".
    readonly property string colorMode: Array.isArray(preset.colors) ? "palette" : preset.colors ?? "theme"
    // The style's theme color names, in turn (empty unless colorMode is "palette").
    readonly property var palette: Array.isArray(preset.colors) ? preset.colors : []
    // True when every group gets its own color (rainbow, shades or palette).
    readonly property bool rainbow: colorMode === "rainbow" || colorMode === "shades" || colorMode === "palette"
    // How solid islands and tabs are, 0–1, or -1 (= the theme's).
    readonly property real groupOpacity: root.validOpacity(preset.groupOpacity) ? preset.groupOpacity : -1
    readonly property int groupSpacing: preset.groupSpacing ?? 6
    // Groups with a background or border are a bit shorter than the bar.
    readonly property bool groupsHaveFrame: ["fill", "outline", "island"].includes(groupStyle)
    readonly property int groupInset: groupsHaveFrame ? 4 : 0
    // Space between a group's edge and its first/last module.
    readonly property int groupPadding: groupStyle === "tab" ? 8 : groupsHaveFrame ? 3 : 0
    readonly property int groupRadius: preset.round ? Math.round(moduleHeight / 2) : ["island", "tab"].includes(groupStyle) ? Theme.radiusLg : radius
    // ============================================================
    // MODULES
    // ============================================================
    // A module's size ACROSS the bar (its height in a top bar, its width
    // in a left bar). The name is kept so older modules keep working.
    readonly property int moduleHeight: thickness - groupInset * 2
    // A bit tighter in a compact top/bottom bar, where only icons show.
    readonly property int modulePadding: compact && !vertical ? Math.max(3, (preset.padding ?? 6) - 2) : preset.padding ?? 6
    readonly property int iconSpacing: preset.spacing ?? 6
    // null in a style file = follow the theme.
    readonly property int radius: preset.radius ?? Theme.radiusMd
    // compact: icons only, in every position (clock and recording keep their text).
    readonly property bool showLabels: (preset.labels ?? true) && !compact
    readonly property bool textIcons: preset.textIcons ?? false
    readonly property bool separators: preset.separators ?? false
    // The window title doesn't fit across a vertical bar.
    readonly property bool showTitle: (preset.title ?? true) && !vertical
    // ============================================================
    // MODULE LOOKS (see styles/_default.jsonc, "look")
    // ============================================================
    // Every look a BarModule can have, in menu order.
    readonly property var moduleLooks: ["plain", "colored", "chip", "square", "filled", "pill", "solid", "outline", "underline", "split", "edge", "dot"]
    // Names shown in the edit mode inspector.
    readonly property var lookLabels: ({
        "plain": "Plain",
        "colored": "Colored",
        "chip": "Chip",
        "filled": "Filled",
        "pill": "Pill",
        "solid": "Solid",
        "outline": "Outline",
        "underline": "Underline",
        "split": "Split",
        "square": "Square",
        "edge": "Edge",
        "box": "Box",
        "fill": "Fill",
        "text": "Text",
        "dot": "Dot",
        "ring": "Ring",
        "bracket": "Bracket"
    })
    // How a module with a value can be drawn (edit mode › Display), in menu order.
    readonly property var moduleDisplays: ["text", "bar", "bartext", "ring", "dots", "steps", "graph"]
    readonly property var displayLabels: ({
        "text": "Text",
        "bar": "Bar",
        "bartext": "Bar + text",
        "ring": "Ring",
        "dots": "Dots",
        "steps": "Steps",
        "graph": "Graph"
    })
    // The file in components/displays/ that draws each one ("text" has none).
    // ADD A DISPLAY: add a file there (value 0-1, color, optional history),
    // its name above and here.
    readonly property var displayFiles: ({
        "bar": "Bar",
        "bartext": "Bar",
        "ring": "Ring",
        "dots": "Dots",
        "steps": "Steps",
        "graph": "Graph"
    })
    // Theme color names a module can take ("accent" = the theme's accent).
    readonly property var moduleColors: ["accent", "red", "orange", "yellow", "lime", "green", "teal", "cyan", "sky", "blue", "purple", "magenta", "pink"]
    // What a module shows: icon and text, only the icon, or only the text.
    readonly property var showModes: ["both", "icon", "text"]
    // The look of every module: bar.json "look" > the style's "look" > "plain".
    readonly property string look: moduleLooks.includes(settings.look) ? settings.look : moduleLooks.includes(preset.look) ? preset.look : "plain"
    // Per-module settings from edit mode: name -> {look, color, show}.
    readonly property var moduleOverrides: settings.modules ?? ({
    })

    // One setting of one module, or fallback when it has none.
    function moduleValue(name, key, fallback) {
        const own = name ? moduleOverrides[name] : undefined;
        return own && own[key] !== undefined && own[key] !== null ? own[key] : fallback;
    }

    // ============================================================
    // BEHAVIOR ("bar" settings, see the top of this file)
    // ============================================================
    readonly property var effects: Appearance.data?.effects ?? ({
    })
    // false = every bar animation is instant. The bar's own setting wins
    // over "effects": { "animations" } (the shell-wide one, if any).
    readonly property bool animate: typeof settings.animations === "boolean" ? settings.animations : effects.animations !== false
    // false = no module opens a hover card.
    readonly property bool popouts: settings.popouts !== false
    // false = no module slides out sliders or buttons on hover.
    readonly property bool expands: settings.expands !== false
    // false = no background highlight under the mouse.
    readonly property bool hoverHighlight: settings.hoverHighlight !== false
    // ms over a module before its card opens.
    readonly property int popoutDelay: Number.isInteger(settings.popoutDelay) && settings.popoutDelay >= 0 && settings.popoutDelay <= 3000 ? settings.popoutDelay : 350
    // Card delay choices for the menu: [ms, label].
    readonly property var popoutDelays: [[150, "Fast"], [350, "Normal"], [800, "Slow"]]
    // 2 = twice as fast, 0.5 = half as fast.
    readonly property real animationSpeed: typeof effects.animationSpeed === "number" && effects.animationSpeed > 0 ? effects.animationSpeed : 1

    // ============================================================
    // PLUGIN SETTINGS (Control Menu › Style › Bar › Plugin settings)
    // ============================================================
    // Each value: the "bar" setting if it's valid, else the default here.
    // The plugins read these; the menu writes the "bar" keys.
    // [short name, time zone] per city, the first is shown first.
    readonly property var defaultWorldClocks: [["NYC", "America/New_York"], ["LON", "Europe/London"], ["TYO", "Asia/Tokyo"]]
    readonly property var worldClocks: Array.isArray(settings.worldClocks) && settings.worldClocks.length > 0 ? settings.worldClocks : defaultWorldClocks
    // Minutes the timer starts from.
    readonly property int timerMinutes: Number.isInteger(settings.timerMinutes) && settings.timerMinutes > 0 ? settings.timerMinutes : 25
    // What ping measures against.
    readonly property string pingHost: typeof settings.pingHost === "string" && settings.pingHost !== "" ? settings.pingHost : "1.1.1.1"
    // Watts that fill the power plugin's bar or ring.
    readonly property real powerMax: typeof settings.powerMax === "number" && settings.powerMax > 0 ? settings.powerMax : 30
    // The git plugin's repo: the files, and the history ("" = a normal repo).
    readonly property string gitWorkTree: typeof settings.gitWorkTree === "string" && settings.gitWorkTree !== "" ? settings.gitWorkTree : "~/.config/quickshell"
    readonly property string gitDir: typeof settings.gitDir === "string" ? settings.gitDir : "~/.shell-git"
    // Ports the ports plugin never shows (9222 = Brave's DevTools).
    readonly property var portsHidden: Array.isArray(settings.portsHidden) ? settings.portsHidden : [9222]
    // Services the services plugin shows and starts / stops.
    readonly property var devServices: Array.isArray(settings.devServices) ? settings.devServices : ["postgresql"]
    // Minutes of a focus session, and the saved bar to switch to ("" = keep the bar).
    readonly property int focusMinutes: Number.isInteger(settings.focusMinutes) && settings.focusMinutes > 0 ? settings.focusMinutes : 25
    readonly property string focusBar: typeof settings.focusBar === "string" ? settings.focusBar : ""
    // A finished command this long (seconds) or longer sends a notification; 0 = never.
    readonly property int lastCommandNotify: Number.isInteger(settings.lastCommandNotify) && settings.lastCommandNotify >= 0 ? settings.lastCommandNotify : 10
    // The sun plugin's own place {lat, lon}, or null (= the weather location).
    readonly property var sunPlace: typeof settings.sunLat === "number" && typeof settings.sunLon === "number" ? ({
        "lat": settings.sunLat,
        "lon": settings.sunLon
    }) : null

    // Duration to use for an animation that normally takes ms.
    function anim(ms) {
        return animate ? Math.round(ms / animationSpeed) : 0;
    }

    // ============================================================
    // TEXT
    // ============================================================
    readonly property string font: Theme.fontFamily
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    // null in a style file = follow the theme.
    readonly property int fontSize: preset.fontSize ?? Theme.fontMedium
    readonly property int iconSize: fontSize + 2
    // Values under the icons in a vertical bar are a bit smaller.
    readonly property int labelSize: vertical ? Math.max(8, fontSize - 2) : fontSize
    // ============================================================
    // INDICATORS
    // ============================================================
    readonly property string workspaceIndicator: preset.workspace ?? "fill"
    readonly property string clockStyle: preset.clock ?? "plain"
    // Bar clock: 24-hour (default) or 12-hour, with or without seconds.
    // Set from Control Menu › Setup › System › Date & Time.
    readonly property bool clock24: settings.clock24 !== false
    readonly property bool clockSeconds: settings.clockSeconds === true
    readonly property int workspaceSize: moduleHeight - (workspaceIndicator === "box" ? 2 : groupInset > 0 ? 6 : 4)
    // ============================================================
    // LAYOUT
    // ============================================================
    // Per side: the "bar" settings > the style's layout > the default layout.
    // A new object every time any bar setting is saved...
    readonly property var wantedLayout: ({
        "left": layoutSide("left"),
        "center": layoutSide("center"),
        "right": layoutSide("right")
    })
    // ...so the bar uses these instead: each side is only replaced when
    // its modules really changed. Otherwise every saved setting (a look,
    // a color) would rebuild every module, and edit mode's inspector with it.
    property var layoutLeft: []
    property var layoutCenter: []
    property var layoutRight: []
    // The whole layout, for reading (BarEditor, menus).
    readonly property var layout: ({
        "left": layoutLeft,
        "center": layoutCenter,
        "right": layoutRight
    })

    // Copies a side of wantedLayout over only when its content differs.
    function updateLayout() {
        const want = root.wantedLayout;
        if (JSON.stringify(want.left) !== JSON.stringify(root.layoutLeft))
            root.layoutLeft = want.left;

        if (JSON.stringify(want.center) !== JSON.stringify(root.layoutCenter))
            root.layoutCenter = want.center;

        if (JSON.stringify(want.right) !== JSON.stringify(root.layoutRight))
            root.layoutRight = want.right;

    }

    onWantedLayoutChanged: root.updateLayout()

    function layoutSide(side) {
        const fromSettings = settings.layout ? settings.layout[side] : undefined;
        const fromStyle = chosen.layout ? chosen.layout[side] : undefined;
        const fromDefaults = defaults.layout ? defaults.layout[side] : undefined;
        return fromSettings ?? fromStyle ?? fromDefaults ?? [];
    }

    // A number from 0 to 1.
    function validOpacity(value) {
        return typeof value === "number" && value >= 0 && value <= 1;
    }

    // ============================================================
    // READING THE FILES
    // ============================================================
    // Parses a .jsonc text: full-line // comments are removed first.
    function parse(text, name) {
        try {
            return JSON.parse(String(text || "{}").replace(/^\s*\/\/.*$/gm, ""));
        } catch (error) {
            console.warn("BarStyle:", name, "is not valid JSON:", error);
            return null;
        }
    }

    // Reloads the style list (the Style menu calls this on open).
    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;

    }

    Component.onCompleted: {
        root.updateLayout();
        root.refresh();
    }

    // styles/_default.jsonc: every setting and its default.
    FileView {
        id: defaultsFile

        path: root.stylesDir + "/_default.jsonc"
        blockLoading: true
        watchChanges: true
        atomicWrites: false
        onLoaded: {
            root.defaults = root.parse(defaultsFile.text(), "styles/_default.jsonc") || {
            };
            root.refresh();
        }
        onFileChanged: reload()
        onLoadFailed: (error) => {
            console.warn("BarStyle: styles/_default.jsonc is missing - the bar uses built-in fallbacks");
        }
    }

    // styles/<style>.jsonc: the chosen style.
    FileView {
        id: chosenFile

        path: root.stylesDir + "/" + root.style + ".jsonc"
        blockLoading: true
        watchChanges: true
        atomicWrites: false
        onLoaded: {
            root.chosen = root.parse(chosenFile.text(), "styles/" + root.style + ".jsonc") || {
            };
            root.refresh();
        }
        onFileChanged: reload()
        onLoadFailed: (error) => {
            console.warn("BarStyle: no styles/" + root.style + ".jsonc - using the defaults");
            root.chosen = {
            };
        }
    }

    // Prints one line per style: "<id><TAB><file on one line, no comments>".
    // Files starting with _ (like _default.jsonc) are not styles.
    Process {
        id: listProcess

        command: ["sh", "-c", "for f in \"$1\"/*.jsonc; do [ -f \"$f\" ] || continue; id=${f##*/}; id=${id%.jsonc}; case $id in _*) continue;; esac; printf '%s\\t' \"$id\"; grep -v '^[[:space:]]*//' \"$f\" | tr '\\n\\t' '  '; echo; done", "sh", root.stylesDir]

        stdout: StdioCollector {
            onStreamFinished: {
                const found = {
                };
                for (const line of text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab <= 0)
                        continue;

                    const id = line.slice(0, tab);
                    const data = root.parse(line.slice(tab + 1), "styles/" + id + ".jsonc");
                    if (data)
                        found[id] = Object.assign({
                    }, root.defaults, data);

                }
                root.presets = found;
                root.order = Object.keys(found).sort((a, b) => {
                    return (found[a].order ?? 999) - (found[b].order ?? 999) || String(found[a].label).localeCompare(String(found[b].label));
                });
            }
        }

    }

}
