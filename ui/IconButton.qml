/**
 * IconButton.qml
 * ------------------------------------------------------------
 * Provides a reusable themed icon button for Quickshell. Displays a centered
 * Unicode or icon-font glyph.
 *
 * HOW TO MODIFY:
 * - Change implicitWidth and implicitHeight to adjust the default size.
 * - Use iconColor to specify a custom icon color.
 * - Modify color bindings to customize normal and hover backgrounds.
 * - Configure animation speed in Appearance > Effects.
 * - Modify shared colors and typography in Theme.qml.
 *
 * NOTE:
 * - The icon property expects a Unicode or icon-font glyph.
 * - The icon is rendered using Theme.fontFamily.
 * - Button dimensions can be overridden by the parent.
 * - Disabled buttons have reduced opacity and cannot be clicked.
 * - The icon uses Theme.textPrimary unless iconColor is overridden.
 * - Animations follow the global Theme settings.
 */

import "../appearance" as Style
import QtQuick

Rectangle {
    id: root

    // Defines the icon glyph displayed in the center of the button.
    property string icon: ""
    // Sets the icon font size in pixels.
    property int iconSize: 18
    // Exposes a configurable icon color.
    property color iconColor: Style.Theme.textPrimary

    // Emitted when the enabled button is clicked.
    signal clicked()

    implicitWidth: 40
    implicitHeight: 40
    radius: Style.Theme.radius
    // Changes the background color when the button is hovered.
    color: mouseArea.containsMouse ? Style.Theme.surfaceHover : Style.Theme.surface
    // Reduces opacity when the button is disabled.
    opacity: enabled ? 1 : 0.5

    // Displays the centered icon using the shared theme typography.
    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.iconColor
        font.family: Style.Theme.fontFamily
        font.pixelSize: root.iconSize
    }

    // Handles hover detection and button clicks.
    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        // Emits the button's clicked signal.
        onClicked: root.clicked()
    }

    // Animates background color changes using global effects settings.
    Behavior on color {
        enabled: Style.Theme.animationsEnabled

        ColorAnimation {
            duration: Style.Theme.animationDuration
        }

    }

}
