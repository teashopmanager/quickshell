/**
 * NotificationPopups.qml
 * ------------------------------------------------------------
 * Window that stacks notification cards in a screen corner.
 *
 * HOW TO MODIFY:
 * - Change position, width, margin, timeout and maxVisible under
 *   "notifications" in state/appearance.json.
 * - Change the card in NotificationCard.qml.
 *
 * NOTE:
 * - Add it once in shell.qml: Notifications.NotificationPopups {}
 * - The window is only as large as the cards, so the rest of the
 *   screen stays clickable.
 * - Bottom positions show the newest card at the bottom.
 * - ScriptModel keeps each card alive while others come and go.
 */

import "../../services" as Services
import "../../appearance" as Style
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: root

    readonly property var service: Services.NotificationService
    readonly property bool atTop: !root.service.position.startsWith("bottom")
    readonly property bool atLeft: root.service.position.endsWith("left")
    readonly property bool centered: root.service.position === "top" || root.service.position === "bottom"

    // The monitor Hyprland has focused, or the first one.
    screen: Quickshell.screens.find((item) => {
        return Hyprland.focusedMonitor && item.name === Hyprland.focusedMonitor.name;
    }) || Quickshell.screens[0]
    visible: root.service.popups.length > 0
    color: "transparent"
    implicitWidth: root.service.width
    implicitHeight: Math.max(1, stack.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: root.atTop
        bottom: !root.atTop
        left: root.atLeft
        right: !root.atLeft && !root.centered
    }

    margins {
        top: root.service.margin
        bottom: root.service.margin
        left: root.service.margin
        right: root.service.margin
    }

    // Cards, newest first (or newest last at the bottom).
    ListView {
        id: stack

        anchors.fill: parent
        implicitHeight: contentHeight
        interactive: false
        spacing: Style.Theme.spacingSm
        verticalLayoutDirection: root.atTop ? ListView.TopToBottom : ListView.BottomToTop
        // ScriptModel keeps existing cards (and their countdowns)
        // when a notification is added or removed.
        model: ScriptModel {
            values: root.service.popups
        }

        delegate: NotificationCard {
            required property var modelData

            width: stack.width
            notification: modelData
        }

        add: Transition {
            enabled: Style.Theme.animationsEnabled

            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Style.Theme.animationDuration
            }

            NumberAnimation {
                property: "x"
                from: root.atLeft ? -40 : 40
                to: 0
                duration: Style.Theme.animationDuration
                easing.type: Easing.OutCubic
            }

        }

        remove: Transition {
            enabled: Style.Theme.animationsEnabled

            NumberAnimation {
                property: "opacity"
                to: 0
                duration: Style.Theme.animationDuration
            }

        }

        displaced: Transition {
            enabled: Style.Theme.animationsEnabled

            NumberAnimation {
                property: "y"
                duration: Style.Theme.animationDuration
                easing.type: Easing.OutCubic
            }

        }

    }

}
