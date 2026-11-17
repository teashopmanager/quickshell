/**
 * Card.qml
 * ------------------------------------------------------------
 * Provides a reusable themed card container for Quickshell. Supports selected
 * and outlined appearances, optional mouse interaction and smooth hover
 * transitions.
 *
 * HOW TO MODIFY:
 * - Change implicitWidth and implicitHeight to adjust the default size.
 * - Change Theme.radius in Theme.qml to adjust corner roundness.
 * - Modify color bindings to customize normal and hover backgrounds.
 * - Configure animation speed in Appearance > Effects.
 * - Change shared colors in themes/<id>/theme.json.
 *
 * NOTE:
 * - Mouse interaction is disabled by default.
 * - Selected cards use a 2px accent border.
 * - Outlined cards use a 1px border when not selected.
 * - The selected state takes priority over outlined.
 * - Child elements can be placed directly inside the card.
 * - Animations follow the global Theme settings.
 */

import "../appearance" as Style
import QtQuick

Rectangle {
    id: root

    // Highlights the card with an accent-colored border when selected.
    property bool selected: false
    // Enables hover effects and click interaction.
    property bool clickable: false
    // Displays a border when the card is not selected.
    property bool outlined: true

    // Emitted when a clickable and enabled card is clicked.
    signal clicked()

    implicitWidth: 200
    implicitHeight: 120
    radius: Style.Theme.radius
    // Changes the background color when a clickable card is hovered.
    color: clickable && mouseArea.containsMouse ? Style.Theme.surfaceHover : Style.Theme.surface
    // Gives selected cards priority over the outlined border.
    border.width: selected ? 2 : outlined ? 1 : 0
    border.color: selected ? Style.Theme.accent : Style.Theme.border

    // Handles mouse hover and click interaction when enabled.
    MouseArea {
        id: mouseArea

        anchors.fill: parent
        hoverEnabled: root.clickable
        enabled: root.clickable && root.enabled
        cursorShape: Qt.PointingHandCursor
        // Emits the card's clicked signal.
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
