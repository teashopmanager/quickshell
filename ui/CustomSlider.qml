/**
 * CustomSlider.qml
 * ------------------------------------------------------------
 * Provides a reusable themed slider for Quickshell. Allows users to select a
 * numeric value within a range.
 *
 * HOW TO MODIFY:
 * - Change from and to to adjust the default value range.
 * - Change implicitWidth and implicitHeight to adjust the default size.
 * - Modify border.width and border.color to customize the handle border.
 * - Change shared colors in themes/<id>/theme.json and Theme.qml.
 * - To extend it:
 *     4. Use inherited Slider signals to handle value changes.
 *
 * NOTE:
 * - Value handling and keyboard interaction are inherited from Slider.
 * - The filled track and handle follow visualPosition.
 * - Slider dimensions can be overridden by the parent.
 * - This component is independent of Dashboard-specific modules.
 */

import "../appearance" as Style
import QtQuick
import QtQuick.Controls

Slider {
    id: root

    // Sets the thickness of the slider track in pixels.
    property int trackHeight: 6
    // Sets the diameter of the draggable slider handle.
    property int handleSize: 18

    from: 0
    to: 100
    value: 50
    stepSize: 1
    // Updates the value continuously while dragging.
    live: true
    implicitWidth: 200
    implicitHeight: 32

    background: Rectangle {
        x: root.leftPadding
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.availableWidth
        height: root.trackHeight
        radius: height / 2
        color: Style.Theme.surfaceHover

        // Fills the track according to the current visual position.
        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: Style.Theme.accent
        }

    }

    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: root.topPadding + root.availableHeight / 2 - height / 2
        width: root.handleSize
        height: root.handleSize
        radius: width / 2
        color: Style.Theme.accent
        border.width: 2
        border.color: Style.Theme.background
    }

}
