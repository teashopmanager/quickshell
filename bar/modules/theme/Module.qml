import QtQuick
import Quickshell
import "../../../appearance"
import "../../../services" as Services
import "../.."
import "../../components"
/**
 * theme/Module.qml
 * ------------------------------------------------------------
 * theme: the color theme's icon and name.
 *   left click   Control Menu › Style › Theme
 *   scroll       next / previous theme (and its wallpaper, if it has one)
 *   hover        card with the theme's colors
 * Variants (edit mode): Name, Icon only, Swatches (the theme's colors).
 *
 * HOW TO MODIFY:
 *   The themes come from themes/<id>/theme.json through ThemeManager;
 *   "name" and "icon" there are shown here.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "pink"
    readonly property var themes: ThemeManager.themes ?? []
    // The active theme from ThemeManager ({id, name, icon, iconColor, colors, wallpaper}).
    readonly property var current: ThemeManager.current
    // The theme's colors as [name, color] pairs, for the card and Swatches.
    readonly property var colors: root.current && root.current.colors ? Object.keys(root.current.colors).map((key) => {
        return [key, root.current.colors[key]];
    }) : []

    // Switches to the theme step themes away (1 = next, -1 = previous).
    function cycle(step) {
        if (root.themes.length === 0)
            return ;

        const index = Math.max(0, root.themes.findIndex((t) => {
            return t.id === ThemeManager.currentTheme;
        }));
        const next = root.themes[(index + step + root.themes.length) % root.themes.length];
        ThemeManager.setTheme(next.id);
        // A theme may bring its own wallpaper, as in Style › Theme.
        if (next.wallpaper && next.wallpaper !== "")
            Services.WallpaperService.setWallpaper(next.wallpaper);

    }

    variants: ["name", "icon", "swatches"]
    variantLabels: ({
        "icon": "Icon only"
    })
    icon: root.current && root.current.icon ? root.current.icon : "\u{F03D8}"
    textIcon: "thm"
    label: root.variant === "name" ? ThemeManager.currentName : ""
    customSource: root.variant === "swatches" ? Qt.resolvedUrl("variants/Swatches.qml") : ""
    clickable: true
    menuRoute: "style.theme"
    onScrolled: (delta) => {
        return root.cycle(delta > 0 ? -1 : 1);
    }

    popout: Component {
        Column {
            spacing: 6

            PopoutRow {
                name: "Theme"
                value: ThemeManager.currentName
            }

            // One dot per theme color.
            Row {
                spacing: 4

                Repeater {
                    model: root.colors

                    delegate: Rectangle {
                        required property var modelData

                        width: 16
                        height: 16
                        radius: 8
                        color: modelData[1]
                        border.width: 1
                        border.color: BarColors.border
                    }

                }

            }

            PopoutRow {
                name: "Scroll"
                value: "next theme (" + root.themes.length + ")"
                valueColor: BarColors.muted
            }

        }

    }

}
