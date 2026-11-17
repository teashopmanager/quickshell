/**
 * SelectableItem.qml
 * ------------------------------------------------------------
 * Provides a reusable base for selectable list rows. Highlights selected and
 * hovered rows and handles clicks.
 *
 * HOW TO MODIFY:
 * - Modify the color binding to customize selected and hover states.
 * - Configure animation speed in Appearance > Effects.
 * - To extend it:
 *     1. Build list rows on top of it (AppItem, ClipboardEntry, MenuItem).
 *     2. Place a RowLayout or other content inside the row.
 *
 * NOTE:
 * - The parent owns the selection and sets selected.
 * - clicked is emitted when the row is clicked.
 * - pointerEntered is emitted when the mouse enters the row.
 * - The MouseArea lies below the content, so buttons inside
 *   the row stay clickable.
 * - Animations follow the global Theme settings.
 */

import "../appearance" as Style
import QtQuick

Rectangle {
    id: root

    // Highlights the row when selected.
    property bool selected: false
    // Indicates whether the mouse is over the row.
    readonly property bool hovered: mouseArea.containsMouse

    // Emitted when the row is clicked.
    signal clicked()
    // Emitted when the mouse enters the row.
    signal pointerEntered()

    implicitHeight: 44
    radius: Style.Theme.radiusSm
    // Highlights selected and hovered rows.
    color: root.selected ? Style.Theme.surfaceHover : root.hovered ? Style.Theme.surface : "transparent"

    // Handles hover and clicks below the row content.
    MouseArea {
        id: mouseArea

        anchors.fill: parent
        z: -1
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onEntered: root.pointerEntered()
    }

    // Animates selection changes using global effects settings.
    Behavior on color {
        enabled: Style.Theme.animationsEnabled

        ColorAnimation {
            duration: Style.Theme.animationDuration
        }

    }

}
