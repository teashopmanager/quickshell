/**
 * CustomButton.qml
 * ------------------------------------------------------------
 * Provides a reusable themed button for Quickshell. Supports optional text and
 * icon glyphs, filled and outlined appearances, hover effects and disabled
 * states.
 *
 * HOW TO MODIFY:
 * - Change implicitWidth and implicitHeight to adjust the default size.
 * - Modify color and border bindings to customize its appearance.
 * - Change spacing inside Row to adjust the icon-to-text distance.
 * - Modify Text font properties to customize typography.
 * - Configure animations in Appearance > Effects.
 * - Modify shared colors and typography in Theme.qml.
 *
 * NOTE:
 * - The icon property expects a Unicode or icon-font glyph.
 * - Button dimensions can be overridden by the parent.
 * - Disabled buttons have reduced opacity and cannot be clicked.
 * - Theme colors should be defined in themes/<id>/theme.json.
 * - Animations follow the global Theme settings.
 */

import "../appearance" as Style
import QtQuick

Rectangle {
    id: root

    // Defines the text displayed inside the button.
    property string text: ""
    // Defines an optional icon glyph displayed before the text.
    property string icon: ""
    // Switches between filled and outlined button appearances.
    property bool outlined: false

    // Emitted when the enabled button is clicked.
    signal clicked()

    implicitWidth: 160
    implicitHeight: 48
    radius: Style.Theme.radius
    // Changes the background based on enabled, hover and outline states.
    color: !enabled ? Style.Theme.surface : mouseArea.containsMouse ? Style.Theme.surfaceHover : outlined ? "transparent" : Style.Theme.surface
    border.width: outlined ? 1 : 0
    border.color: Style.Theme.border
    // Reduces the opacity when the button is disabled.
    opacity: enabled ? 1 : 0.5

    // Arranges the optional icon and button label horizontally.
    Row {
        anchors.centerIn: parent
        spacing: 10

        // Displays the icon only when an icon glyph is provided.
        Text {
            visible: root.icon !== ""
            text: root.icon
            color: Style.Theme.accent
            font.family: Style.Theme.fontFamily
            font.pixelSize: 18
            anchors.verticalCenter: parent.verticalCenter
        }

        // Displays the button label using the shared theme typography.
        Text {
            text: root.text
            color: Style.Theme.textPrimary
            font.family: Style.Theme.fontFamily
            font.pixelSize: 13
            font.bold: true
            anchors.verticalCenter: parent.verticalCenter
        }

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
