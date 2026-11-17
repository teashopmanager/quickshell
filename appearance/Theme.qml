/**
 * Theme.qml
 * ------------------------------------------------------------
 * Provides the shared design system for all Quickshell components. Exposes
 * colors from the active palette and defines consistent typography, spacing,
 * corner radii and visual effects.
 *
 * HOW TO MODIFY:
 * - Change theme colors in themes/<id>/theme.json.
 * - Change everything else in state/appearance.json: theme,
 *   font, text and icon sizes, spacing, rounding, transparency,
 *   shadows, animations and window sizes.
 * - Or use Control Menu › Style for theme, font and background.
 * - To extend it:
 *     1. Add new color keys to every palette in themes/<id>/theme.json.
 *     2. Expose new colors as readonly properties below.
 *     3. Add new appearance properties if needed.
 *     4. Use the new properties in your QML components.
 *
 * NOTE:
 * - This is a shared singleton used throughout Quickshell.
 * - Colors automatically update when the active theme changes.
 * - Typography, layout and effects follow state/appearance.json.
 * - UI components should reference Theme instead of hardcoding styles.
 * - Window shadows are rendered by individual Quickshell components.
 * - Transition styles are implemented by individual components.
 */

import "." as ThemeModule
import QtQuick
import Quickshell
pragma Singleton

Singleton {
    id: root

    // References the active color palette from ThemeManager.
    readonly property var palette: ThemeModule.ThemeManager.palette
    // Look-and-feel values from state/appearance.json.
    readonly property var appearance: ThemeModule.Appearance
    // Defines the main background color for windows and panels.
    readonly property color background: palette.background
    // Defines the background color for cards and controls.
    readonly property color surface: palette.surface
    // Defines the background color for hovered elements.
    readonly property color surfaceHover: palette.surfaceHover
    // Defines the primary text color for headings and content.
    readonly property color textPrimary: palette.textPrimary
    // Defines the secondary text color for descriptions and hints.
    readonly property color textSecondary: palette.textSecondary
    // Defines the accent color for active and highlighted elements.
    readonly property color accent: palette.accent
    // Defines the color used for borders and separators.
    readonly property color border: palette.border
    // Status colors: "success", "warning", "error" in theme.json "colors".
    readonly property color success: palette.success ?? accent
    readonly property color warning: palette.warning ?? accent
    readonly property color error: palette.error ?? accent
    // "dark" or "light" ("mode" in theme.json).
    readonly property string mode: ThemeModule.ThemeManager.mode
    // More colors for other apps ("extra" in theme.json), e.g. Theme.extra.orange.
    readonly property var extra: ThemeModule.ThemeManager.extra
    // The terminal colors ("terminal" in theme.json), e.g. Theme.terminal.red.
    readonly property var terminal: ThemeModule.ThemeManager.terminal
    // Preserves the existing typography service reference.
    readonly property var typography: appearance
    // Sets the font family used throughout Quickshell.
    // Chosen in Control Menu › Style › Font and saved by FontManager.qml.
    readonly property string fontFamily: ThemeModule.FontManager.currentFont
    // Sets the small font size for captions and metadata.
    readonly property int fontSmall: typography.captionSize
    // Sets the medium font size for regular text and controls.
    readonly property int fontMedium: typography.bodySize
    // Sets the large font size for section headings.
    readonly property int fontLarge: Math.max(typography.bodySize, typography.headingSize - 4)
    // Sets the title font size for page headings.
    readonly property int fontTitle: typography.headingSize
    // Icon sizes for Nerd Font glyphs, set in Appearance.qml.
    readonly property int iconSmall: appearance.iconSmall
    readonly property int iconMedium: appearance.iconMedium
    readonly property int iconLarge: appearance.iconLarge
    readonly property int iconXl: appearance.iconXl
    // Base interface spacing, set in Appearance.qml.
    readonly property int uiSpacing: appearance.uiSpacing
    // Base corner radius, set in Appearance.qml.
    readonly property int cornerRadius: appearance.cornerRadius
    // Space around page content.
    readonly property int pageMargin: appearance.pageMargin
    // Space between Dashboard widgets.
    readonly property int widgetSpacing: appearance.widgetSpacing
    // Extra-small spacing for compact gaps.
    readonly property int spacingXs: Math.max(2, Math.round(uiSpacing / 3))
    // Small spacing for icons and nearby text.
    readonly property int spacingSm: Math.max(2, Math.round(uiSpacing * 2 / 3))
    // Medium spacing between related elements.
    readonly property int spacingMd: uiSpacing
    // Large spacing for padding and sections.
    readonly property int spacingLg: Math.round(uiSpacing * 4 / 3)
    // Extra-large spacing between major sections.
    readonly property int spacingXl: uiSpacing * 2
    // Small corner radius for compact controls.
    readonly property int radiusSm: Math.max(0, Math.round(cornerRadius * 0.6))
    // Medium corner radius for buttons and inputs.
    readonly property int radiusMd: cornerRadius
    // Large corner radius for cards and containers.
    readonly property int radiusLg: Math.round(cornerRadius * 1.6)
    // Extra-large corner radius for panels and windows.
    readonly property int radiusXl: Math.round(cornerRadius * 2.4)
    // Preserves compatibility with components using Theme.radius.
    readonly property int radius: radiusMd
    // Enables or disables interface animations.
    readonly property bool animationsEnabled: appearance.animationsEnabled
    // Defines the duration of interface animations in milliseconds.
    readonly property int animationDuration: appearance.animationDuration
    // Defines the selected interface transition style.
    // Supported values: "fade", "slide", "scale".
    readonly property string transitionStyle: appearance.transitionStyle
    // Defines surface opacity as a value between 0.3 and 1.0.
    readonly property real surfaceOpacity: appearance.transparency / 100
    // Enables or disables shadows on Quickshell surfaces.
    readonly property bool shadowsEnabled: appearance.shadowsEnabled
    // Defines shadow strength between 1 and 20.
    readonly property int shadowStrength: appearance.shadowStrength
    // ── Theme colors for modules (added by color-controlmenu.py) ──
    // Status color from the theme's terminal blue.
    readonly property color info: (terminal || {
    }).blue || accent

    // A theme color by name: a terminal color ("blue", "brightRed"),
    // an extra color ("orange", "muted") or "accent". Unknown -> accent.
    function named(name) {
        const t = terminal || {
        };
        const e = extra || {
        };
        if (name && t[name])
            return t[name];

        if (name && e[name])
            return e[name];

        return accent;
    }

    // base mixed with a bit of color, e.g. a tinted icon box:
    // Theme.tint(Theme.surface, Theme.named("blue"), 0.18)
    function tint(base, color, amount) {
        const c = Qt.darker(color, 1);
        return Qt.tint(base, Qt.rgba(c.r, c.g, c.b, amount));
    }

}
