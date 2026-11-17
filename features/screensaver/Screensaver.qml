/**
 * Screensaver.qml
 * ------------------------------------------------------------
 * The screensaver: a design on every screen, above all windows, that closes as
 * soon as the mouse moves or a key is pressed.
 *
 * RESPONSIBILITY:
 * - Shows the chosen design (designs/) on one overlay window per screen.
 * - Closes on mouse movement, a click, scrolling or any key.
 * - IPC "screensaver" so hypridle (and the Control Menu) can start it.
 *
 * HOW TO MODIFY:
 * - ADD A DESIGN: a file in designs/ plus one line in designs/Designs.js.
 * - Change the design in Control Menu › Style › Screensaver, or with
 *   "screensaver": { "design": "starfield" } in state/appearance.json.
 * - Change when it starts in Control Menu › Setup › Power › Screensaver after.
 * - Change how far the mouse must move to close it with moveThreshold.
 *
 * NOTE:
 * - It does not lock the computer; Setup › Power › Lock after does that.
 * - hypridle runs "qs ipc call screensaver start" after the idle time and
 *   "stop" when you come back. power.py writes those lines and skips the
 *   start while Toggle › Screensaver is off or Caffeine is on.
 * - Created by the Control Menu module modules/screensaver/ScreensaverMenu.qml.
 * - Control it by hand:
 *     qs ipc call screensaver start | stop | toggle | isActive
 *     qs ipc call screensaver preview mystify     (any design id, "" = chosen)
 */

import "../../appearance" as Style
import "designs/Designs.js" as Designs
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    // Indicates whether the screensaver is showing.
    property bool active: false
    // Design shown by a preview, "" = the chosen one.
    property string previewDesign: ""
    // When it started (ms), so the first mouse events are ignored.
    property real startedAt: 0
    // Pixels the mouse must move before the screensaver closes.
    property int moveThreshold: 12
    // ms after starting during which mouse movement is ignored
    // (the window appearing under the cursor sends a move event).
    property int settleTime: 800
    // True while a preview (not the real screensaver) is showing.
    property bool previewing: false

    // Emitted when it closes; wasPreview tells if it was a preview.
    signal stopped(bool wasPreview)

    // The chosen design id (Control Menu › Style › Screensaver).
    readonly property string design: Style.Appearance.data?.screensaver?.design ?? Designs.list[0].id
    // The design on screen right now.
    readonly property var shown: Designs.find(root.previewDesign !== "" ? root.previewDesign : root.design)

    // Starts the chosen design.
    function start() {
        root.previewDesign = "";
        root.previewing = false;
        root.show();
    }

    // Starts a design right away, e.g. from the Control Menu.
    function preview(id) {
        root.previewDesign = id || "";
        root.previewing = true;
        root.show();
    }

    function show() {
        root.startedAt = Date.now();
        root.active = true;
    }

    // Closes the screensaver.
    function stop() {
        if (!root.active)
            return ;

        const wasPreview = root.previewing;
        root.active = false;
        root.previewDesign = "";
        root.previewing = false;
        root.stopped(wasPreview);
    }

    // One window per screen, only while active (closing destroys the
    // designs, so nothing keeps animating in the background).
    Variants {
        model: root.active ? Quickshell.screens : []

        PanelWindow {
            id: window

            required property ShellScreen modelData

            screen: modelData
            color: "black"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "screensaver"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Any key closes it.
            Item {
                anchors.fill: parent
                focus: true
                Keys.onPressed: (event) => {
                    event.accepted = true;
                    root.stop();
                }

                // The design, faded in.
                Loader {
                    id: designLoader

                    anchors.fill: parent
                    source: "designs/" + root.shown.file
                    opacity: 0
                    Component.onCompleted: fadeIn.start()

                    NumberAnimation {
                        id: fadeIn

                        target: designLoader
                        property: "opacity"
                        to: 1
                        duration: 800
                        easing.type: Easing.OutCubic
                    }
                }

                // Mouse movement, clicks and scrolling close it.
                MouseArea {
                    property bool hasStart: false
                    property real startX: 0
                    property real startY: 0

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.AllButtons
                    cursorShape: Qt.BlankCursor
                    onPositionChanged: (mouse) => {
                        // The first position after settling is the starting point.
                        if (Date.now() - root.startedAt < root.settleTime || !hasStart) {
                            startX = mouse.x;
                            startY = mouse.y;
                            hasStart = true;
                            return ;
                        }
                        if (Math.abs(mouse.x - startX) + Math.abs(mouse.y - startY) > root.moveThreshold)
                            root.stop();

                    }
                    onPressed: root.stop()
                    onWheel: root.stop()
                }

            }

        }

    }

    // Control from hypridle, keybinds and the terminal.
    IpcHandler {
        target: "screensaver"

        function start(): void {
            root.start();
        }

        function stop(): void {
            root.stop();
        }

        function toggle(): void {
            if (root.active)
                root.stop();
            else
                root.start();
        }

        // Shows a design now, e.g. preview starfield ("" = the chosen one).
        function preview(design: string): void {
            root.preview(design);
        }

        function isActive(): bool {
            return root.active;
        }
    }

}
