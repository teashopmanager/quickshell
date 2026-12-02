import QtQuick
import Quickshell
import "../../../services" as Services
import "../.."
import "../../components"
/**
 * wallpaper/Module.qml
 * ------------------------------------------------------------
 * wallpaper: the background's name.
 *   left click   next wallpaper
 *   right click  Control Menu › Style › Background
 *   scroll       next / previous wallpaper
 *   hover        card with a thumbnail
 * Variants (edit mode): Name, Thumbnail (the image as icon), Icon only.
 *
 * HOW TO MODIFY:
 *   Wallpapers come from WallpaperService (~/.config/quickshell/wallpapers).
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "teal"
    readonly property var service: Services.WallpaperService
    readonly property var wallpapers: root.service.wallpapers ?? []
    readonly property string current: root.service.current ?? ""
    // "forest-03.jpg" -> "forest-03".
    readonly property string name: root.current !== "" ? root.service.fileName(root.current).replace(/\.[^.]+$/, "") : "none"

    // Switches to the wallpaper step away (1 = next, -1 = previous).
    function cycle(step) {
        const list = root.wallpapers;
        if (list.length === 0)
            return ;

        const index = Math.max(0, list.indexOf(root.current));
        root.service.setWallpaper(list[(index + step + list.length) % list.length]);
    }

    variants: ["name", "thumbnail", "icon"]
    variantLabels: ({
        "icon": "Icon only"
    })
    icon: "\u{F02E9}"
    iconSource: root.variant === "thumbnail" && root.current !== "" ? "file://" + root.current : ""
    textIcon: "wal"
    label: root.variant === "icon" ? "" : root.name
    maxLabelWidth: 140
    clickable: true
    menuRoute: "style.background"
    menuButton: Qt.RightButton
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            root.cycle(1);

    }
    onScrolled: (delta) => {
        return root.cycle(delta > 0 ? -1 : 1);
    }

    popout: Component {
        Column {
            spacing: 6

            Image {
                visible: root.current !== ""
                width: 220
                height: 124
                source: root.current !== "" ? "file://" + root.current : ""
                sourceSize.width: 440
                sourceSize.height: 248
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            PopoutRow {
                name: "Wallpaper"
                value: root.name
            }

            PopoutRow {
                name: "Click / scroll"
                value: "next (" + root.wallpapers.length + ")"
                valueColor: BarColors.muted
            }

        }

    }

}
