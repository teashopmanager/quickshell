import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../.."
/**
 * workspaces/Module.qml
 * ------------------------------------------------------------
 * The workspaces on this screen, sorted by number. Click to switch.
 * A row in a top/bottom bar, a column in a left/right bar.
 * The active one follows "workspace" in the style:
 *   box        box with a border
 *   fill       filled with the accent color
 *   text       accent-colored, bold number
 *   underline  accent line under the number
 *   dot        dots instead of numbers
 *   bracket    [1] 2 3
 *
 * ADD A LOOK: pick a name, add it to the comment above and to
 * styles/_default.jsonc, then handle it in width/color/text below.
 */
Grid {
    id: root

    // Set by the bar (BarGroup.qml).
    property ShellScreen screen: null
    readonly property HyprlandMonitor monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property string mode: BarStyle.workspaceIndicator
    readonly property bool vertical: BarStyle.vertical
    // Dark numbers, for a rainbow-colored group (set by BarGroup).
    property bool onColor: false
    readonly property var workspaces: Array.from(Hyprland.workspaces.values).filter((workspace) => {
        return workspace.id > 0 && workspace.monitor === root.monitor;
    }).sort((a, b) => {
        return a.id - b.id;
    })

    rows: vertical ? -1 : 1
    columns: vertical ? 1 : -1
    spacing: mode === "dot" ? 2 : vertical ? 1 : 0
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter

    Repeater {
        model: root.workspaces

        delegate: Rectangle {
            id: button

            required property HyprlandWorkspace modelData
            readonly property bool isActive: modelData.active
            readonly property bool hovered: mouse.containsMouse

            // ---- Size ----
            width: root.mode === "dot" ? 14 : root.vertical ? BarStyle.workspaceSize : root.mode === "bracket" ? label.implicitWidth + 2 : Math.max(BarStyle.workspaceSize, label.implicitWidth + 8)
            height: root.mode === "dot" && root.vertical ? 14 : root.mode === "underline" && !root.vertical ? BarStyle.moduleHeight : BarStyle.workspaceSize
            // ---- Background ----
            radius: ["box", "underline"].includes(root.mode) ? 0 : Math.max(0, BarStyle.radius - 2)
            color: root.mode === "fill" && isActive ? BarColors.accent : root.mode === "box" && isActive ? BarColors.surface : hovered ? (root.onColor ? BarColors.hoverOnColor : BarColors.hover) : "transparent"
            border.width: root.mode === "box" && (isActive || hovered) ? 1 : 0
            border.color: BarColors.surface

            // ---- Number ----
            Text {
                id: label

                visible: root.mode !== "dot"
                anchors.centerIn: parent
                text: root.mode !== "bracket" ? button.modelData.id : button.isActive ? "[" + button.modelData.id + "]" : " " + button.modelData.id + " "
                color: root.onColor ? BarColors.onAccent : root.mode === "fill" && button.isActive ? BarColors.onAccent : ["text", "underline", "bracket"].includes(root.mode) && button.isActive ? BarColors.accent : button.isActive || button.hovered ? BarColors.foreground : BarColors.muted
                font.bold: root.mode !== "box" && button.isActive
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize
            }

            // ---- underline: accent line under the active one ----
            Rectangle {
                visible: root.mode === "underline" && button.isActive
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 2
                color: root.onColor ? BarColors.onAccent : BarColors.accent
            }

            // ---- dot: bigger accent dot for the active one ----
            Rectangle {
                visible: root.mode === "dot"
                anchors.centerIn: parent
                width: button.isActive ? 8 : 6
                height: width
                radius: width / 2
                color: root.onColor ? BarColors.onAccent : button.isActive ? BarColors.accent : button.hovered ? BarColors.foreground : BarColors.muted
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: button.modelData.activate()
            }
        }
    }
}
