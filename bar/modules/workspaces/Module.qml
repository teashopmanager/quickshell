import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../.."
/**
 * workspaces/Module.qml
 * ------------------------------------------------------------
 * The workspaces on this screen, sorted by number. Click to switch,
 * scroll to go to the next or previous one.
 * A row in a top/bottom bar, a column in a left/right bar.
 * The active one follows the look chosen in edit mode, else "workspace"
 * in the style:
 *   box        box with a border
 *   fill       filled with the accent color
 *   text       accent-colored, bold number
 *   underline  accent line under the number
 *   dot        dots instead of numbers
 *   bracket    [1] 2 3
 *   pill       a rounded pill that slides to the active number
 *   ring       dots, a ring slides to the active one
 * The color (edit mode) replaces the accent color in every look.
 * Variants (edit mode): Numbers, Apps (icons of the open apps instead of
 * the number), Count (the number and how many windows are on it).
 *
 * HOW TO MODIFY:
 *   ADD A LOOK: add its name to "looks" below, to the comment above and
 *               to styles/_default.jsonc, then handle it in size, color
 *               and text below. A sliding look also sets "slides".
 *   SPEED:      the slider's duration is in "Behavior on" at the bottom.
 *
 * NOTE: this is not a BarModule (it draws its own buttons), so it reads
 * its look and color from BarStyle.moduleValue itself.
 *
 * Category: Desktop (groups it in edit mode's Add plugin list)
 */
Item {
    id: root

    // Set by the bar (BarGroup.qml).
    property ShellScreen screen: null
    property string moduleName: "workspaces"
    // Dark numbers, for a colored group (set by BarGroup).
    property bool onColor: false
    // Every look this module has, shown in the edit mode inspector.
    readonly property var looks: ["box", "fill", "text", "underline", "dot", "bracket", "pill", "ring"]
    // numbers: the number (as before) · apps: the open apps' icons ·
    // count: the number and how many windows are on it.
    readonly property var variants: ["numbers", "apps", "count"]
    readonly property var variantLabels: ({
    })
    readonly property string variant: {
        const own = BarStyle.moduleValue(moduleName, "variant", "");
        return variants.includes(own) ? own : "numbers";
    }
    // Most app icons shown per workspace ("apps").
    readonly property int maxApps: 3
    // The chosen look; dots can't hold icons or counts, so "apps" and
    // "count" draw the dot looks as a sliding pill.
    readonly property string mode: {
        const own = BarStyle.moduleValue(moduleName, "look", "");
        const chosen = looks.includes(own) ? own : BarStyle.workspaceIndicator;
        return variant !== "numbers" && (chosen === "dot" || chosen === "ring") ? "pill" : chosen;
    }

    // A window's app id / class ("kitty"), for its icon.
    function appIdOf(toplevel) {
        return toplevel?.wayland?.appId || toplevel?.lastIpcObject?.class || "";
    }
    // The accent color, or the color chosen in edit mode.
    readonly property color accent: BarColors.named(BarStyle.moduleValue(moduleName, "color", "accent"))
    // Looks drawn by one shape that slides to the active workspace.
    readonly property bool slides: mode === "pill" || mode === "ring"
    readonly property bool dots: mode === "dot" || mode === "ring"
    readonly property bool vertical: BarStyle.vertical
    readonly property HyprlandMonitor monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property var workspaces: Array.from(Hyprland.workspaces.values).filter((workspace) => {
        return workspace.id > 0 && workspace.monitor === root.monitor;
    }).sort((a, b) => {
        return a.id - b.id;
    })
    // The button of the active workspace (set by the buttons), for the slider.
    property Item activeButton: null

    // Next (step 1) or previous (step -1) workspace on this screen.
    function cycle(step) {
        const list = root.workspaces;
        if (list.length === 0)
            return ;

        const index = list.findIndex((w) => {
            return w.active;
        });
        const next = list[(index + step + list.length) % list.length];
        next.activate();
    }

    implicitWidth: grid.implicitWidth
    implicitHeight: grid.implicitHeight

    // Scroll anywhere on the module to switch workspace.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            return root.cycle(event.angleDelta.y > 0 ? -1 : 1);
        }
    }

    // ---- The sliding shape (pill, ring), under the buttons ----
    Rectangle {
        id: slider

        readonly property Item target: root.activeButton
        readonly property int size: root.mode === "ring" ? 12 : 0

        visible: root.slides && target !== null
        width: root.mode === "ring" ? size : target ? target.width : 0
        height: root.mode === "ring" ? size : target ? target.height : 0
        x: target ? grid.x + target.x + (target.width - width) / 2 : 0
        y: target ? grid.y + target.y + (target.height - height) / 2 : 0
        radius: root.mode === "ring" ? width / 2 : Math.max(0, BarStyle.radius - 2)
        color: root.mode === "pill" ? (root.onColor ? BarColors.onAccent : root.accent) : "transparent"
        border.width: root.mode === "ring" ? 2 : 0
        border.color: root.onColor ? BarColors.onAccent : root.accent

        // Small dot in the middle of the ring.
        Rectangle {
            visible: root.mode === "ring"
            anchors.centerIn: parent
            width: 4
            height: 4
            radius: 2
            color: parent.border.color
        }

        Behavior on x {
            enabled: BarStyle.animate

            NumberAnimation {
                duration: BarStyle.anim(260)
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }

        }

        Behavior on y {
            enabled: BarStyle.animate

            NumberAnimation {
                duration: BarStyle.anim(260)
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }

        }

        Behavior on width {
            enabled: BarStyle.animate

            NumberAnimation {
                duration: BarStyle.anim(200)
            }

        }

    }

    Grid {
        id: grid

        rows: root.vertical ? -1 : 1
        columns: root.vertical ? 1 : -1
        spacing: root.dots ? 2 : root.vertical ? 1 : 0
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter

        Repeater {
            model: root.workspaces

            delegate: Rectangle {
                id: button

                required property HyprlandWorkspace modelData
                readonly property bool isActive: modelData.active
                readonly property bool hovered: mouse.containsMouse

                // Tells the slider where to go.
                function claim() {
                    if (button.isActive)
                        root.activeButton = button;

                }

                onIsActiveChanged: claim()
                Component.onCompleted: claim()
                // ---- Size ----
                // The workspace's windows (for "apps" and "count").
                readonly property var windows: root.variant === "numbers" ? [] : Array.from(modelData.toplevels?.values ?? [])
                readonly property var appIcons: root.variant !== "apps" ? [] : windows.map((t) => {
                    return BarApps.icon(root.appIdOf(t));
                }).filter((path, index, all) => {
                    return path !== "" && all.indexOf(path) === index;
                }).slice(0, root.maxApps)

                width: root.mode === "ring" ? 16 : root.mode === "dot" ? 14 : root.vertical ? Math.max(BarStyle.workspaceSize, content.implicitWidth + 4) : root.mode === "bracket" ? content.implicitWidth + 2 : Math.max(BarStyle.workspaceSize, content.implicitWidth + 8)
                height: root.dots && root.vertical ? (root.mode === "ring" ? 16 : 14) : root.mode === "underline" && !root.vertical ? BarStyle.moduleHeight : BarStyle.workspaceSize
                // ---- Background ----
                radius: ["box", "underline"].includes(root.mode) ? 0 : Math.max(0, BarStyle.radius - 2)
                color: root.mode === "fill" && isActive ? root.accent : root.mode === "box" && isActive ? BarColors.surface : hovered && !(root.slides && isActive) ? (root.onColor ? BarColors.hoverOnColor : BarColors.hover) : "transparent"
                border.width: root.mode === "box" && (isActive || hovered) ? 1 : 0
                border.color: BarColors.surface

                // ---- Number, app icons, window count ----
                Row {
                    id: content

                    visible: !root.dots
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        id: label

                        // "apps" shows the icons instead, when there are any.
                        visible: button.appIcons.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.mode !== "bracket" ? button.modelData.id : button.isActive ? "[" + button.modelData.id + "]" : " " + button.modelData.id + " "
                        color: root.onColor ? (root.mode === "pill" && button.isActive ? BarColors.foreground : BarColors.onAccent) : ["fill", "pill"].includes(root.mode) && button.isActive ? BarColors.onAccent : ["text", "underline", "bracket"].includes(root.mode) && button.isActive ? root.accent : button.isActive || button.hovered ? BarColors.foreground : BarColors.muted
                        font.bold: root.mode !== "box" && button.isActive
                        font.family: BarStyle.font
                        font.pixelSize: BarStyle.fontSize

                        Behavior on color {
                            ColorAnimation {
                                duration: BarStyle.anim(180)
                            }

                        }

                    }

                    // "apps": one icon per app on the workspace.
                    Repeater {
                        model: button.appIcons

                        delegate: Image {
                            required property string modelData

                            anchors.verticalCenter: parent.verticalCenter
                            width: BarStyle.iconSize
                            height: BarStyle.iconSize
                            source: modelData
                            sourceSize.width: BarStyle.iconSize * 2
                            sourceSize.height: BarStyle.iconSize * 2
                            asynchronous: true
                            opacity: button.isActive || button.hovered ? 1 : 0.6
                        }

                    }

                    // "count": how many windows, small and raised.
                    Text {
                        visible: root.variant === "count" && button.windows.length > 0
                        anchors.top: parent.top
                        text: button.windows.length
                        color: label.color
                        opacity: 0.75
                        font.family: BarStyle.font
                        font.pixelSize: Math.max(8, BarStyle.fontSize - 3)
                    }

                }

                // ---- underline: accent line under the active one ----
                Rectangle {
                    visible: root.mode === "underline" && button.isActive
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 2
                    color: root.onColor ? BarColors.onAccent : root.accent
                }

                // ---- dot and ring: a dot per workspace ----
                // In "ring" the active one has no dot: the ring slides over it.
                Rectangle {
                    visible: root.mode === "dot" || (root.mode === "ring" && !button.isActive)
                    anchors.centerIn: parent
                    width: root.mode === "dot" && button.isActive ? 8 : 6
                    height: width
                    radius: width / 2
                    color: root.onColor ? BarColors.onAccent : root.mode === "dot" && button.isActive ? root.accent : button.hovered ? BarColors.foreground : BarColors.muted

                    Behavior on width {
                        enabled: BarStyle.animate

                        NumberAnimation {
                            duration: BarStyle.anim(160)
                        }

                    }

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

}
