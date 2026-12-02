import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../.."
import "../../components"
/**
 * scratchpad/Module.qml
 * ------------------------------------------------------------
 * scratchpad: shows when a special workspace (scratchpad) has windows,
 * and how many. Hidden otherwise.
 *   left click   show / hide the special workspace
 *   scroll       the next special workspace, if you have several
 *   hover        card with every special workspace and its windows
 * Variants (edit mode): Count, Apps (the first window's app icon).
 *
 * NOTE: uses hl.dsp.workspace.toggle_special (Hyprland 0.55+ Lua).
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "blue"
    // Special workspaces with windows: [{name, windows: [toplevel, ...]}].
    readonly property var specials: Array.from(Hyprland.workspaces.values).filter((w) => {
        return w.id < 0 && Array.from(w.toplevels?.values ?? []).length > 0;
    }).map((w) => {
        return {
            "name": String(w.name).replace(/^special:/, ""),
            "windows": Array.from(w.toplevels.values)
        };
    })
    // Which special workspace the click shows (scroll changes it).
    property int chosen: 0
    readonly property var target: root.specials.length > 0 ? root.specials[Math.min(root.chosen, root.specials.length - 1)] : null
    readonly property int count: root.specials.reduce((sum, s) => {
        return sum + s.windows.length;
    }, 0)

    function appIdOf(toplevel) {
        return toplevel?.wayland?.appId || toplevel?.lastIpcObject?.class || "";
    }

    variants: ["count", "apps"]
    visible: root.count > 0
    icon: "\u{F09FE}"
    iconSource: root.variant === "apps" && root.target ? BarApps.icon(root.appIdOf(root.target.windows[0])) : ""
    textIcon: "spc"
    label: String(root.count)
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton && root.target)
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.workspace.toggle_special(\"" + root.target.name + "\")"]);

    }
    onScrolled: (delta) => {
        if (root.specials.length > 1)
            root.chosen = (root.chosen + (delta > 0 ? -1 : 1) + root.specials.length) % root.specials.length;

    }

    popout: Component {
        Column {
            spacing: 2

            Repeater {
                model: root.specials

                delegate: PopoutRow {
                    required property var modelData

                    name: modelData.name + (root.target && root.target.name === modelData.name ? "  ·  click" : "")
                    value: modelData.windows.map((t) => {
                        return root.appIdOf(t) || "window";
                    }).join(", ")
                }

            }

        }

    }

}
