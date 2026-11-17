/**
 * CustomToggle.qml
 * ------------------------------------------------------------
 * Provides a reusable themed toggle switch for Quickshell. Represents a
 * boolean on/off setting using a rounded track and a circular handle with
 * animated state transitions.
 *
 * HOW TO MODIFY:
 * - Change implicitWidth and implicitHeight to adjust the default size.
 * - Update the indicator dimensions to match the toggle size.
 * - Change handle width and height to adjust its size.
 * - Modify the x binding to adjust handle spacing and positioning.
 * - Change radius values to customize corner roundness.
 * - Modify shared colors in themes/<id>/theme.json and Theme.qml.
 * - Configure animation speed in Appearance > Effects.
 * - To extend it:
 *     4. Use inherited Switch signals to handle state changes.
 *     5. Connect checked to application state for persistent settings.
 *
 * NOTE:
 * - The checked state and user interaction are inherited from Switch.
 * - The component does not persist its own state.
 * - The handle uses a 4px horizontal inset on both sides.
 * - Labels should be placed in the parent layout.
 * - This component is independent of Dashboard-specific modules.
 * - Animations follow the global Theme settings.
 */

import "../appearance" as Style
import QtQuick
import QtQuick.Controls

Switch {
    id: root

    implicitWidth: 52
    implicitHeight: 30

    indicator: Rectangle {
        id: track

        implicitWidth: 52
        implicitHeight: 30
        // Positions the track within the available Switch area.
        x: root.leftPadding
        y: root.topPadding + root.availableHeight / 2 - height / 2
        radius: height / 2
        color: root.checked ? Style.Theme.accent : Style.Theme.surfaceHover

        // Displays the circular handle indicating the current state.
        Rectangle {
            id: handle

            // Moves the handle between left and right with a 4px inset.
            x: root.checked ? parent.width - width - 4 : 4
            anchors.verticalCenter: parent.verticalCenter
            width: 22
            height: 22
            radius: width / 2
            // Changes the handle color according to the checked state.
            color: root.checked ? Style.Theme.background : Style.Theme.textSecondary

            // Animates handle movement using global effects settings.
            Behavior on x {
                enabled: Style.Theme.animationsEnabled

                NumberAnimation {
                    duration: Style.Theme.animationDuration
                    easing.type: Easing.OutCubic
                }

            }

        }

        // Animates track color changes using global effects settings.
        Behavior on color {
            enabled: Style.Theme.animationsEnabled

            ColorAnimation {
                duration: Style.Theme.animationDuration
            }

        }

    }

    // Removes the default Switch label area.
    // Labels should be provided by the parent component.
    contentItem: Item {
    }

}
