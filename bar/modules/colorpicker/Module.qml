import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * colorpicker/Module.qml
 * ------------------------------------------------------------
 * colorpicker: pick a color anywhere on screen and copy it (hyprpicker).
 *   left click   pick (the color is copied as #rrggbb)
 *   right click  copy the last color again
 *   hover        card with the last color in hex and rgb
 * The last color is shown as a dot. Needs hyprpicker:
 *   sudo pacman -S hyprpicker
 * Variants (edit mode): Dot, Hex (the dot and the code).
 *
 * NOTE: errors (hyprpicker missing) go to notify-send.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "red"
    // The last picked color, "" before the first pick.
    property string swatch: ""
    readonly property color picked: root.swatch !== "" ? root.swatch : "transparent"

    variants: ["dot", "hex"]
    icon: "\u{F020A}"
    textIcon: "pick"
    label: root.variant === "hex" ? root.swatch : ""
    customSource: root.swatch !== "" ? Qt.resolvedUrl("../clipboard/variants/Swatch.qml") : ""
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton && root.swatch !== "")
            Quickshell.execDetached(["wl-copy", root.swatch]);
        else if (mouse.button === Qt.LeftButton && !picker.running)
            picker.running = true;
    }

    Process {
        id: picker

        command: ["hyprpicker", "--autocopy", "--format=hex"]

        stdout: StdioCollector {
            onStreamFinished: {
                const color = text.trim();
                if (/^#[0-9a-fA-F]{6}$/.test(color))
                    root.swatch = color;

            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    Quickshell.execDetached(["notify-send", "-a", "Quickshell", "Color picker", text.trim()]);

            }
        }

    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Last color"
                value: root.swatch !== "" ? root.swatch : "none yet"
                valueColor: root.swatch !== "" ? root.picked : BarColors.muted
            }

            PopoutRow {
                visible: root.swatch !== ""
                name: "RGB"
                value: Math.round(root.picked.r * 255) + ", " + Math.round(root.picked.g * 255) + ", " + Math.round(root.picked.b * 255)
            }

            PopoutRow {
                name: "Click / right click"
                value: "pick / copy again"
                valueColor: BarColors.muted
            }

        }

    }

}
