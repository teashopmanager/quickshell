import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "components"
/**
 * Bar.qml
 * ------------------------------------------------------------
 * One bar per screen. Added in shell.qml with `Bar {}`.
 * You don't need to edit this file:
 *   - how it looks:             styles/ (one .jsonc file per style)
 *   - where it sits:            "position" (top/bottom/left/right) in a style,
 *                               or "bar": { "position": "left" } in appearance.json
 *   - which modules and where:  "layout", see styles/_default.jsonc,
 *                               or drag them in edit mode (BarEditor.qml)
 *   - new modules:              a folder in modules/
 *
 * The center section gets "room": all free space between the left and right
 * sides. It stays centered when it fits, moves toward the emptier side when
 * it needs more space, and the title is cut (or scrolls) only when even that
 * is not enough, so it never covers workspaces or the weather.
 *
 * Controlled from outside with:
 *     qs ipc call topbar toggle | show | hide | isVisible
 *     qs ipc call baredit toggle | start | stop
 */
Scope {
    id: root

    property bool shown: true

    IpcHandler {
        target: "topbar"
        function toggle(): void { root.shown = !root.shown }
        function show(): void { root.shown = true }
        function hide(): void { root.shown = false }
        function isVisible(): bool { return root.shown }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar

            required property ShellScreen modelData
            readonly property string position: BarStyle.position
            readonly property bool vertical: BarStyle.vertical
            readonly property int margin: BarStyle.floatMargin
            // The modules for this screen.
            property BarModules registry: BarModules { screen: bar.modelData }

            screen: modelData
            visible: root.shown
            color: "transparent"
            // Edit mode: the bar takes the keyboard, so Esc works at once.
            // Other windows get no keys until you leave edit mode.
            WlrLayershell.keyboardFocus: BarEditor.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            // Stick to the chosen edge and stretch along it.
            anchors {
                top: bar.position !== "bottom"
                bottom: bar.position !== "top"
                left: bar.position !== "right"
                right: bar.position !== "left"
            }
            implicitHeight: bar.vertical ? 0 : BarStyle.thickness + bar.margin
            implicitWidth: bar.vertical ? BarStyle.thickness + bar.margin : 0

            // Edit mode keys (Tab, 1-9, C, I, H, E, P, L, A, Backspace, Esc):
            // see BarEditor.handleKey. The inspector card handles them too
            // while it has the keyboard (BarPopout keyHandler).
            Item {
                id: keyCatcher

                focus: true
                Keys.onPressed: (event) => {
                    if (BarEditor.active && BarEditor.handleKey(event.key, event.modifiers, bar.modelData.name))
                        event.accepted = true;
                }

                // Takes the keys back when edit mode starts and when the
                // inspector closes (its popup had them).
                Connections {
                    function onActiveChanged() {
                        if (BarEditor.active)
                            keyCatcher.forceActiveFocus();

                    }

                    function onSelectedChanged() {
                        if (BarEditor.active && BarEditor.selected === null)
                            keyCatcher.forceActiveFocus();

                    }

                    target: BarEditor
                }
            }

            // The bar background: full length, or floating.
            // Floating leaves a gap on every side except the one facing the desktop.
            Rectangle {
                id: background

                anchors.fill: parent
                anchors.topMargin: bar.position === "bottom" ? 0 : bar.margin
                anchors.bottomMargin: bar.position === "top" ? 0 : bar.margin
                anchors.leftMargin: bar.position === "right" ? 0 : bar.margin
                anchors.rightMargin: bar.position === "left" ? 0 : bar.margin
                radius: BarStyle.barRadius
                // "fade": the gradient below paints the bar instead.
                color: BarStyle.fade ? "transparent" : BarColors.barColor
                border.width: BarStyle.floating || BarEditor.active ? 1 : 0
                // Accent border while editing.
                border.color: BarEditor.active ? BarColors.accent : BarColors.border

                // "fade": solid at the screen edge, almost see-through toward the desktop.
                Rectangle {
                    id: fade

                    // The screen edge is at the end for bottom/right bars.
                    readonly property bool edgeAtEnd: bar.position === "bottom" || bar.position === "right"

                    anchors.fill: parent
                    visible: BarStyle.fade
                    radius: parent.radius

                    gradient: Gradient {
                        orientation: bar.vertical ? Gradient.Horizontal : Gradient.Vertical

                        GradientStop {
                            position: 0
                            color: fade.edgeAtEnd ? BarColors.fadeColor : BarColors.barColor
                        }

                        GradientStop {
                            position: 1
                            color: fade.edgeAtEnd ? BarColors.barColor : BarColors.fadeColor
                        }
                    }
                }

                // Thin line on the side facing the desktop ("bottomBorder").
                Rectangle {
                    visible: BarStyle.bottomBorder
                    color: BarColors.border
                    width: bar.vertical ? 1 : parent.width
                    height: bar.vertical ? parent.height : 1
                    x: bar.position === "left" ? parent.width - 1 : 0
                    y: bar.position === "top" ? parent.height - 1 : 0
                }

                // The three sections: left/center/right, or top/center/bottom.
                Item {
                    id: sections

                    anchors.fill: parent
                    anchors.leftMargin: bar.vertical ? 0 : BarStyle.edgeMargin
                    anchors.rightMargin: bar.vertical ? 0 : BarStyle.edgeMargin
                    anchors.topMargin: bar.vertical ? BarStyle.edgeMargin : 0
                    anchors.bottomMargin: bar.vertical ? BarStyle.edgeMargin : 0

                    BarSection {
                        id: leftSection

                        side: "left"
                        groups: BarStyle.layoutLeft
                        registry: bar.registry
                        x: 0
                        y: 0
                    }
                    BarSection {
                        id: centerSection

                        // Where the center would sit if it were exactly centered.
                        readonly property int centered: Math.round((parent.width - width) / 2)
                        // First and last x it may use without touching the sides.
                        readonly property int minX: leftSection.width + BarStyle.groupSpacing
                        readonly property int maxX: parent.width - rightSection.width - BarStyle.groupSpacing - width

                        side: "center"
                        colorOffset: BarStyle.layoutLeft.length
                        // All free space between the left and right sides. A short
                        // center stays in the middle; a long one moves toward the
                        // emptier side instead of shrinking.
                        room: bar.vertical ? 0 : Math.max(0, parent.width - leftSection.width - rightSection.width - 2 * BarStyle.groupSpacing)
                        groups: BarStyle.layoutCenter
                        registry: bar.registry
                        x: bar.vertical ? 0 : Math.max(minX, Math.min(centered, maxX))
                        y: bar.vertical ? Math.round((parent.height - height) / 2) : 0
                    }
                    BarSection {
                        id: rightSection

                        side: "right"
                        colorOffset: BarStyle.layoutLeft.length + BarStyle.layoutCenter.length
                        groups: BarStyle.layoutRight
                        registry: bar.registry
                        x: bar.vertical ? 0 : parent.width - width
                        y: bar.vertical ? parent.height - height : 0
                    }

                }
            }

            // Edit mode: the module being dragged follows the mouse along
            // the bar. Drop zones (modules and slots) react to it.
            Rectangle {
                id: ghost

                readonly property bool shown: BarEditor.dragging && BarEditor.dragScreen === bar.modelData.name

                visible: shown
                z: 100
                width: bar.vertical ? BarStyle.moduleHeight : ghostText.implicitWidth + 16
                height: bar.vertical ? ghostText.implicitHeight + 12 : BarStyle.moduleHeight
                // Stays on the bar's middle line, so a drop works a bit off the bar too.
                x: bar.vertical ? Math.round((bar.width - width) / 2) : BarEditor.ghost.x - width / 2
                y: bar.vertical ? BarEditor.ghost.y - height / 2 : Math.round((bar.height - height) / 2)
                radius: BarStyle.radius
                color: BarColors.surface
                border.width: 1
                border.color: BarColors.accent
                Drag.active: shown
                Drag.keys: ["barmodule"]
                Drag.hotSpot.x: width / 2
                Drag.hotSpot.y: height / 2

                Text {
                    id: ghostText

                    anchors.centerIn: parent
                    text: BarEditor.dragName
                    color: BarColors.foreground
                    font.family: BarStyle.font
                    font.pixelSize: BarStyle.labelSize
                }
            }
        }
    }
}
