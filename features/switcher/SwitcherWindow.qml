/**
 * SwitcherWindow.qml
 * ------------------------------------------------------------
 * The window switcher's own popup: looks like ui/CenteredPopup.qml (theme
 * background, border, shadow) but appears and disappears at once, without a
 * transition, and never takes the keyboard.
 *
 * HOW TO MODIFY:
 * - CHANGE THE SPACE AROUND THE CONTENT: padding.
 * - CHANGE THE CORNERS: radius.
 *
 * NOTE:
 * - Shows on the monitor with keyboard focus.
 * - Its size follows contentWidth and contentHeight.
 * - Only the switcher uses it; the shared CenteredPopup keeps its animations.
 */

import "../../appearance" as Style
import Qt5Compat.GraphicalEffects
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: root

    property bool shown: false
    property int contentWidth: 320
    property int contentHeight: 120
    property int padding: Style.Theme.spacingLg
    property real radius: Style.Theme.radiusLg
    property int shadowMargin: 24
    default property alias content: contentArea.data

    PanelWindow {
        id: window

        visible: root.shown
        screen: Quickshell.screens.find((screen) => {
            return screen.name === Hyprland.focusedMonitor?.name;
        }) ?? null
        color: "transparent"
        implicitWidth: root.contentWidth + root.padding * 2 + root.shadowMargin * 2
        implicitHeight: root.contentHeight + root.padding * 2 + root.shadowMargin * 2
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "quickshell-switcher"

        // No anchors: the compositor centers the window on its screen.
        Item {
            anchors.fill: parent
            anchors.margins: root.shadowMargin

            RectangularGlow {
                anchors.fill: background
                anchors.verticalCenterOffset: 3
                visible: Style.Theme.shadowsEnabled
                glowRadius: 4 + Style.Theme.shadowStrength
                spread: 0.15
                color: Qt.rgba(0, 0, 0, Style.Theme.shadowStrength / 25)
                cornerRadius: root.radius
            }

            Rectangle {
                id: background

                anchors.fill: parent
                radius: root.radius
                color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, Style.Theme.surfaceOpacity)
                border.color: Style.Theme.border
                border.width: 1

                Item {
                    id: contentArea

                    anchors.fill: parent
                    anchors.margins: root.padding
                }

            }

        }

    }

}
