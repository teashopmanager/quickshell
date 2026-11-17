/**
 * CustomFlickable.qml
 * ------------------------------------------------------------
 * Provides a reusable scrollable container for Quickshell. Supports mouse
 * wheel, touchpad and drag scrolling.
 *
 * HOW TO MODIFY:
 * - Change scrollbarOffset to move the scrollbar horizontally.
 * - Modify maximumFlickVelocity to limit flick scrolling speed.
 * - Customize ScrollBar background and contentItem for custom styling.
 * - To extend it:
 *     3. Add additional input handlers if needed.
 *     4. Extend the ScrollBar configuration for custom appearance.
 *     5. Configure contentWidth and contentHeight in the parent component.
 *
 * NOTE:
 * - The scrollbar uses the default Qt Quick Controls appearance.
 * - This component does not depend on Theme.qml.
 * - Positive scrollbarOffset values move the scrollbar to the right.
 * - Parent clipping may hide a scrollbar positioned outside the viewport.
 * - Vertical scrolling requires an appropriate contentHeight.
 * - The custom mouse wheel handler scrolls vertically.
 */

import QtQuick
import QtQuick.Controls

Flickable {
    id: root

    // Sets the vertical scrolling distance per standard mouse wheel step.
    property real scrollSpeed: 1000
    // Adjusts the horizontal position of the vertical scrollbar.
    // Positive values move it right; negative values move it left.
    property int scrollbarOffset: 0

    // Allows scrollable content to extend beyond the viewport visually.
    clip: false
    // Prevents scrolling beyond the content boundaries.
    boundsBehavior: Flickable.StopAtBounds
    // Controls how quickly flick scrolling slows down.
    flickDeceleration: 0
    // Limits the maximum flick scrolling speed in pixels per second.
    maximumFlickVelocity: 8000

    // Handles vertical mouse wheel scrolling independently of flick gestures.
    WheelHandler {
        target: null
        acceptedDevices: PointerDevice.Mouse
        // Converts wheel movement into pixels and clamps the scroll position.
        onWheel: (event) => {
            const steps = event.angleDelta.y / 120;
            const distance = steps * root.scrollSpeed;
            const maxY = Math.max(0, root.contentHeight - root.height);
            root.contentY = Math.max(0, Math.min(root.contentY - distance, maxY));
        }
    }

    ScrollBar.vertical: ScrollBar {
        policy: ScrollBar.AsNeeded
        width: 4
        anchors.right: parent.right
        anchors.rightMargin: root.scrollbarOffset
    }

}
