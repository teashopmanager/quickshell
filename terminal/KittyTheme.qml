import "../appearance" as ThemeModule
import QtQuick
import Quickshell
import Quickshell.Io
// KittyTheme.qml
// ------------------------------------------------------------
// Makes kitty follow the Quickshell theme. Every time the theme, the
// font, the terminal style or the "terminal" settings change, this writes
// ~/.config/kitty/quickshell-theme.conf and tells every running kitty
// to reload (SIGUSR1). Open terminals change at once.
//
// SETUP (once): this line at the END of ~/.config/kitty/kitty.conf
//     include quickshell-theme.conf
//
// WHERE THINGS COME FROM:
//   colors    "terminal" in themes/<id>/theme.json (see below)
//   shape     the terminal style: terminal/styles/<id>/style.jsonc
//   icon      "icon" and "iconColor" in themes/<id>/theme.json, for the prompt
//   settings  state/terminal.json:
//                 "opacity": 90       30–100, background transparency in %
//                 "fontSize": 11      pt, leave out to keep kitty's own
//                 "followFont": true  use the Quickshell font in kitty
//                 "contrast": 4.5     minimum readability of built colors
//
// THEME COLORS ("terminal" in theme.json, every key optional):
//   foreground, background, cursor, selection,
//   black, red, green, yellow, blue, magenta, cyan, white,
//   brightBlack, brightRed, brightGreen, brightYellow,
//   brightBlue, brightMagenta, brightCyan, brightWhite
//   Any other key is written to kitty as it is (e.g. "url_color").
// A color the theme gives is used exactly. A missing one is built from
// the theme's 7 shell colors: grays from the theme, the colors (red,
// green, ...) are fixed hues tinted toward the accent, then made
// readable on the background.
Scope {
    id: root

    readonly property var theme: ThemeModule.Theme
    // The theme's own terminal colors ({} if it has none).
    readonly property var themeColors: ThemeModule.ThemeManager.terminal || ({})
    readonly property var settings: TerminalStyle.settings
    readonly property var design: TerminalStyle.preset
    readonly property string confPath: Quickshell.env("HOME") + "/.config/kitty/quickshell-theme.conf"
    // ============================================================
    // SETTINGS
    // ============================================================
    // Accepts 85 or 0.85.
    readonly property int opacity: {
        const value = Number(settings.opacity);
        if (!isFinite(value) || value <= 0)
            return 90;
        return Math.max(30, Math.min(100, Math.round(value <= 1 ? value * 100 : value)));
    }
    readonly property bool followFont: settings.followFont ?? true
    readonly property real fontSize: settings.fontSize ?? 0
    // ============================================================
    // READABILITY (only for colors built here)
    // ============================================================
    // Minimum contrast against the background (WCAG ratio).
    //   3    readable for large text      4.5  normal text (default)
    //   7    very high contrast
    readonly property real minContrast: settings.contrast ?? 4.5
    // Dim text (color8: zsh suggestions, comments) may be dimmer.
    readonly property real dimContrast: Math.min(minContrast, 3)
    // ============================================================
    // BUILT COLORS
    // ============================================================
    // How much of the accent is mixed into each built color (0–1).
    readonly property real accentMix: 0.15
    readonly property color red: tinted("#e06c75")
    readonly property color green: tinted("#98c379")
    readonly property color yellow: tinted("#e5c07b")
    readonly property color blue: tinted("#61afef")
    readonly property color magenta: tinted("#c678dd")
    readonly property color cyan: tinted("#56b6c2")
    // theme.json name -> the color built when the theme doesn't give it.
    readonly property var built: ({
        "foreground": hex(theme.textPrimary),
        "background": hex(theme.background),
        "cursor": hex(theme.accent),
        "selection": hex(theme.accent),
        "black": hex(theme.surface),
        "red": hex(readable(red, minContrast)),
        "green": hex(readable(green, minContrast)),
        "yellow": hex(readable(yellow, minContrast)),
        "blue": hex(readable(blue, minContrast)),
        "magenta": hex(readable(magenta, minContrast)),
        "cyan": hex(readable(cyan, minContrast)),
        "white": hex(readable(theme.textSecondary, minContrast)),
        "brightBlack": hex(readable(theme.border, dimContrast)),
        "brightRed": hex(readable(Qt.lighter(red, 1.15), minContrast)),
        "brightGreen": hex(readable(Qt.lighter(green, 1.15), minContrast)),
        "brightYellow": hex(readable(Qt.lighter(yellow, 1.15), minContrast)),
        "brightBlue": hex(readable(Qt.lighter(blue, 1.15), minContrast)),
        "brightMagenta": hex(readable(Qt.lighter(magenta, 1.15), minContrast)),
        "brightCyan": hex(readable(Qt.lighter(cyan, 1.15), minContrast)),
        "brightWhite": hex(theme.textPrimary)
    })
    // theme.json name -> kitty's name.
    readonly property var kittyNames: ({
        "foreground": "foreground",
        "background": "background",
        "cursor": "cursor",
        "selection": "selection_background",
        "black": "color0",
        "red": "color1",
        "green": "color2",
        "yellow": "color3",
        "blue": "color4",
        "magenta": "color5",
        "cyan": "color6",
        "white": "color7",
        "brightBlack": "color8",
        "brightRed": "color9",
        "brightGreen": "color10",
        "brightYellow": "color11",
        "brightBlue": "color12",
        "brightMagenta": "color13",
        "brightCyan": "color14",
        "brightWhite": "color15"
    })
    // ============================================================
    // THE FILE
    // ============================================================
    readonly property string conf: [
        "# Written by Quickshell (terminal/KittyTheme.qml). Don't edit:",
        "# change the theme, the terminal style or state/terminal.json.",
        "# Theme: " + ThemeModule.ThemeManager.currentName,
        "# Style: " + TerminalStyle.style,
        "# Icon: " + (ThemeModule.ThemeManager.current ? ThemeModule.ThemeManager.current.icon : ""),
        "# IconColor: " + (ThemeModule.ThemeManager.current ? ThemeModule.ThemeManager.current.iconColor : ""),
        "",
        "window_padding_width " + (design.padding ?? 8),
        "cursor_shape " + (design.cursor ?? "beam"),
        "background_opacity " + (opacity / 100).toFixed(2),
        "dynamic_background_opacity yes",
        followFont && theme.fontFamily ? "font_family " + theme.fontFamily : "",
        fontSize > 0 ? "font_size " + fontSize : "",
        "",
        "selection_foreground " + color("background"),
        "cursor_text_color " + color("background"),
        "url_color " + hex(theme.accent),
        "active_border_color " + hex(theme.accent),
        "inactive_border_color " + hex(theme.border),
        "tab_bar_background " + color("background"),
        "active_tab_foreground " + hex(theme.background),
        "active_tab_background " + hex(theme.accent),
        "inactive_tab_foreground " + hex(theme.textSecondary),
        "inactive_tab_background " + hex(theme.surface),
        "",
        ...Object.keys(kittyNames).map((name) => {
            return kittyNames[name] + " " + color(name);
        }),
        "",
        "# Extra kitty keys from the theme",
        ...Object.keys(themeColors).filter((key) => {
            return !(key in kittyNames);
        }).map((key) => {
            return key + " " + themeColors[key];
        }),
        ""
    ].join("\n")

    // The theme's color if it has one, otherwise the built one.
    function color(name) {
        const value = themeColors[name];
        return typeof value === "string" && value !== "" ? value : built[name];
    }
    function luminance(c) {
        const channel = (v) => {
            return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        };
        return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
    }
    function contrast(a, b) {
        const la = luminance(a), lb = luminance(b);
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
    }
    // Mixes the color toward white (dark theme) or black (light theme)
    // in small steps until it reaches the wanted contrast.
    function readable(c, wanted) {
        const bg = theme.background;
        const target = luminance(bg) < 0.5 ? Qt.rgba(1, 1, 1, 1) : Qt.rgba(0, 0, 0, 1);
        let result = c;
        for (let step = 1; step <= 20 && contrast(result, bg) < wanted; step++)
            result = Qt.tint(c, Qt.rgba(target.r, target.g, target.b, step * 0.05));
        return result;
    }
    function hex(c) {
        const part = (value) => {
            return Math.round(value * 255).toString(16).padStart(2, "0");
        };
        return "#" + part(c.r) + part(c.g) + part(c.b);
    }
    function tinted(base) {
        const a = theme.accent;
        return Qt.tint(base, Qt.rgba(a.r, a.g, a.b, accentMix));
    }

    // Writes shortly after the last change, so a theme switch writes once.
    onConfChanged: writeSoon.restart()
    Component.onCompleted: writeSoon.restart()

    Timer {
        id: writeSoon

        interval: 300
        onTriggered: {
            file.setText(root.conf);
            reloadKitty.running = true;
        }
    }

    FileView {
        id: file

        path: root.confPath
        atomicWrites: false
    }

    // Tells every running kitty to reload its config.
    Process {
        id: reloadKitty

        command: ["pkill", "-USR1", "-x", "kitty"]
    }
}
