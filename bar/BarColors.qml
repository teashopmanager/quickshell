/**
 * BarColors.qml
 * ------------------------------------------------------------
 * Every color the bar uses. They come from the active color theme (Control
 * Menu › Style › Theme), so the bar follows the theme; only a style with its
 * own colors doesn't: a list in "colors", or "background", "text" and
 * "accent" set to fixed colors (see styles/_default.jsonc).
 */

import "../appearance"
import QtQuick
import Quickshell
pragma Singleton

// Use them in modules as BarColors.accent, BarColors.muted, ...
// To change a color everywhere in the bar, change it here.
Singleton {
    // ============================================================
    // MAIN
    // ============================================================
    readonly property color accent: BarStyle.fixedAccent !== "" ? BarStyle.fixedAccent : Theme.accent
    readonly property color surface: Theme.surface
    readonly property color border: Theme.border
    // The bar's base color: the style's fixed background, else the theme's.
    readonly property color base: BarStyle.fixedBackground !== "" ? BarStyle.fixedBackground : Theme.background
    // Text on top of the accent color.
    readonly property color onAccent: base
    // ============================================================
    // TEXT AND ICONS
    // ============================================================
    readonly property color foreground: BarStyle.fixedText !== "" ? BarStyle.fixedText : Theme.textPrimary
    // With a fixed text color, muted is that color a bit see-through.
    readonly property color muted: BarStyle.fixedText !== "" ? Qt.rgba(foreground.r, foreground.g, foreground.b, 0.7) : Theme.textSecondary
    readonly property color iconColor: accent
    // ============================================================
    // STATUS (from the theme: success, warning, error)
    // ============================================================
    readonly property color success: Theme.success
    readonly property color warning: Theme.warning
    readonly property color error: Theme.error
    // ============================================================
    // BACKGROUNDS
    // ============================================================
    readonly property color hover: Theme.surfaceHover
    // Between surface and accent: the group after the clock (powerline).
    readonly property color midColor: Qt.tint(surface, Qt.rgba(accent.r, accent.g, accent.b, 0.35))
    // The theme background with the theme's transparency.
    readonly property color translucent: Qt.rgba(base.r, base.g, base.b, Theme.surfaceOpacity)
    // How solid the bar is: "opacity" in the style (0-1), else the theme's.
    readonly property real barAlpha: BarStyle.barOpacity >= 0 ? BarStyle.barOpacity : Theme.surfaceOpacity
    // The bar, from "background" and "opacity" in the style.
    readonly property color barColor: BarStyle.background === "transparent" ? "transparent" : Qt.rgba(base.r, base.g, base.b, barAlpha)
    // "fade": the bar's color on the desktop side, almost see-through.
    readonly property color fadeColor: Qt.rgba(base.r, base.g, base.b, barAlpha * 0.2)
    // Islands and tabs: "groupOpacity" in the style (0-1), else the theme's.
    readonly property color islandColor: BarStyle.groupOpacity >= 0 ? Qt.rgba(base.r, base.g, base.b, BarStyle.groupOpacity) : translucent
    // ============================================================
    // RAINBOW (styles with "colors": "rainbow")
    // ============================================================
    // Theme color names, in order. Change the order or the names here.
    readonly property var rainbowNames: ["red", "orange", "yellow", "green", "blue", "magenta"]
    // Hover on a rainbow-colored group: the group's color, a bit darker.
    readonly property color hoverOnColor: Qt.rgba(onAccent.r, onAccent.g, onAccent.b, 0.18)
    // ============================================================
    // SHADES (styles with "colors": "shades")
    // ============================================================
    // Groups take turns along shadePattern.
    //   "accent"  a shade of the theme's accent color
    //   "gray"    a shade of the theme's surface (its own gray)
    // ["accent", "gray"]          alternates
    // ["accent", "gray", "gray"]  more gray, fewer colored groups
    readonly property var shadePattern: ["accent", "gray"]
    // Lightness changes, used in turn by each kind (bigger = more different).
    readonly property var accentSteps: [0, -0.14, 0.12, -0.24]
    readonly property var graySteps: [0, 0.08, 0.16, 0.04]

    function shade(index) {
        const kind = shadePattern[index % shadePattern.length];
        // How many groups of the same kind came before this one.
        let count = 0;
        for (let i = 0; i < index; i++) {
            if (shadePattern[i % shadePattern.length] === kind)
                count++;

        }
        const base = kind === "gray" ? surface : accent;
        const steps = kind === "gray" ? graySteps : accentSteps;
        const lightness = Math.max(0.12, Math.min(0.88, base.hslLightness + steps[count % steps.length]));
        // Pure grays have no hue (-1): keep them gray.
        const hue = base.hslHue < 0 ? 0 : base.hslHue;
        const saturation = base.hslHue < 0 ? 0 : base.hslSaturation;
        return Qt.hsla(hue, saturation, lightness, 1);
    }

    // The rainbow color for a group number, repeating after the last one.
    function rainbow(index) {
        const count = rainbowNames.length;
        return Theme.named(rainbowNames[((index % count) + count) % count]);
    }

    // The style's own fixed color for a group number, repeating after the last one.
    function paletteColor(index) {
        const list = BarStyle.palette;
        if (list.length === 0)
            return accent;

        return list[((index % list.length) + list.length) % list.length];
    }

    // Color of group number index in rainbow, shades or palette mode.
    function groupColor(index) {
        switch (BarStyle.colorMode) {
        case "shades":
            return shade(index);
        case "palette":
            return paletteColor(index);
        default:
            return rainbow(index);
        }
    }

}
