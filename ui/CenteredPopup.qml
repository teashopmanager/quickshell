/**
 * CenteredPopup.qml
 * ------------------------------------------------------------
 * Provides a reusable centered popup window for Quickshell. Combines the
 * Wayland overlay window, the shared opening and closing transitions, a soft
 * shadow and the themed background.
 *
 * HOW TO MODIFY:
 * - Set contentWidth and contentHeight to size the popup.
 * - Set keyboardFocus to WlrKeyboardFocus.OnDemand for popups
 *   that should not take exclusive keyboard focus.
 * - Configure window shadows and transitions in Appearance > Effects.
 * - To extend it:
 *     3. Expose new state through readonly properties if needed.
 *
 * NOTE:
 * - Call open(), close() or toggle() to control the popup.
 * - The window stays visible until the closing transition ends.
 * - The window only exists while it is open (or closing): it is created
 *   on open() and destroyed after the closing transition, which saves
 *   memory for windows you rarely use. keepLoaded: true keeps it, for
 *   windows that should open as fast as possible (Control Menu, ...).
 * - The content declared inside lives in a holder item that is moved into
 *   the window when it is created and out before it is destroyed, so the
 *   owner's ids and functions work whether the window exists or not.
 * - The popup does not include IPC; the owner defines it.
 * - Surface opacity is independent of window shadows.
 * - Uses the shared Theme singleton and TransitionContainer.
 */

import "../appearance" as Style
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    // Defines the content dimensions, excluding the shadow space.
    property int contentWidth: 480
    property int contentHeight: 480
    // Defines the space between the background edge and the content.
    property int padding: Style.Theme.spacingLg
    // Defines the background corner roundness.
    property real radius: Style.Theme.radiusLg
    // Reserves space for the shadow around the popup.
    property int shadowMargin: 24
    // Controls how the popup receives keyboard input.
    property int keyboardFocus: WlrKeyboardFocus.Exclusive
    // true keeps the window created between uses (opens a little faster,
    // costs memory). false creates it on open() and destroys it when closed.
    property bool keepLoaded: false
    // The transition state of the window, null while it doesn't exist.
    readonly property var container: loader.item ? loader.item.transitionState : null
    // Indicates whether the popup is open or opening.
    readonly property bool isOpen: root.container ? root.container.isOpen : false
    // Indicates whether the window is visible, including while closing.
    readonly property bool windowActive: root.container ? root.container.windowActive : false
    // Places the popup content on the background.
    default property alias content: holder.data

    // Emitted when the opening transition completes.
    signal opened()
    // Emitted when the closing transition completes.
    signal closed()

    // Creates the window if needed, then starts the opening transition.
    function open() {
        loader.active = true;
        if (root.container)
            root.container.open();

    }

    // Starts the closing transition.
    function close() {
        if (root.container)
            root.container.close();

    }

    // Toggles between opening and closing.
    function toggle() {
        if (root.isOpen)
            root.close();
        else
            root.open();
    }

    // Destroys the window after it has closed (unless keepLoaded).
    function unload() {
        if (root.keepLoaded || root.windowActive)
            return ;

        // Take the content out first, so it isn't destroyed with the window.
        holder.parent = null;
        loader.active = false;
    }

    // Keeps the content while the window doesn't exist; sized like the
    // window's content area so implicit sizes are right before opening.
    Item {
        id: holder

        width: root.contentWidth - root.padding * 2
        height: root.contentHeight - root.padding * 2
    }

    LazyLoader {
        id: loader

        active: root.keepLoaded

        // Centered overlay window.
        PanelWindow {
            id: window

            // Lets CenteredPopup reach the transition state from outside.
            readonly property var transitionState: container

            // Remains visible until the closing transition finishes.
            visible: container.windowActive
            color: "transparent"
            // Includes shadow space without changing the content size.
            implicitWidth: root.contentWidth + root.shadowMargin * 2
            implicitHeight: root.contentHeight + root.shadowMargin * 2
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.keyboardFocus

            anchors {
                top: true
                left: true
            }

            // Keeps the complete popup centered on the screen.
            margins {
                top: Math.round((window.screen.height - window.implicitHeight) / 2)
                left: Math.round((window.screen.width - window.implicitWidth) / 2)
            }

            // Animates the popup and its shadow.
            TransitionContainer {
                id: container

                anchors.fill: parent
                anchors.margins: root.shadowMargin
                onOpened: root.opened()
                onClosed: {
                    root.closed();
                    Qt.callLater(root.unload);
                }

                // Draws a soft shadow without covering the transparent popup.
                RectangularGlow {
                    anchors.fill: background
                    anchors.verticalCenterOffset: 3
                    visible: Style.Theme.shadowsEnabled
                    glowRadius: 4 + Style.Theme.shadowStrength
                    spread: 0.15
                    color: Qt.rgba(0, 0, 0, Style.Theme.shadowStrength / 25)
                    cornerRadius: root.radius

                    Behavior on color {
                        enabled: Style.Theme.animationsEnabled

                        ColorAnimation {
                            duration: Style.Theme.animationDuration
                            easing.type: Easing.InOutCubic
                        }

                    }

                    Behavior on glowRadius {
                        enabled: Style.Theme.animationsEnabled

                        NumberAnimation {
                            duration: Style.Theme.animationDuration
                            easing.type: Easing.InOutCubic
                        }

                    }

                }

                // Popup background.
                Rectangle {
                    id: background

                    anchors.fill: parent
                    radius: root.radius
                    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, Style.Theme.surfaceOpacity)
                    border.color: Style.Theme.border
                    border.width: 1

                    // Receives the content declared inside CenteredPopup.
                    Item {
                        id: contentArea

                        anchors.fill: parent
                        anchors.margins: root.padding
                        Component.onCompleted: holder.parent = contentArea
                    }

                }

            }

        }

    }

}
