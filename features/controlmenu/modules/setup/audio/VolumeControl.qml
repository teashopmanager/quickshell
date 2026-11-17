/**
 * VolumeControl.qml
 * ------------------------------------------------------------
 * Reusable volume control for audio output, input and applications.
 *
 * Displays a title, volume percentage, mute button and slider.
 * Sends volume and mute requests to its parent component.
 *
 * HOW TO MODIFY:
 * - Change the default title, icon and mutedIcon.
 * - Adjust spacing and slider dimensions below.
 * - Modify accent and mutedColor to customize the colors.
 * - Change the slider appearance in CustomSlider.qml.
 * - To extend it:
 *     1. Add new properties for additional audio information.
 *     2. Add UI elements to display the new information.
 *     3. Define new signals for additional audio actions.
 *     4. Connect the signals to AudioService through the parent.
 */

import "../../../../../ui" as Common
import "../../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    // Label displayed above the volume slider.
    property string title: "OUTPUT VOLUME"
    // Current system volume provided by the parent.
    property int volume: 0
    // Indicates whether the audio target is muted.
    property bool muted: false
    // Icons displayed for unmuted and muted audio.
    property string icon: "󰕾"
    property string mutedIcon: "󰝟"
    // Colors used for the volume percentage.
    property color accent: Style.Theme.accent
    property color mutedColor: Style.Theme.error
    // Stores the latest requested volume until confirmed by the backend.
    property int requestedVolume: -1
    // Prevents outdated backend values from resetting the slider.
    property bool waitingForUpdate: false

    // Requests a volume change from the parent.
    signal volumeRequested(int value)
    // Requests a mute toggle from the parent.
    signal muteRequested()

    Layout.fillWidth: true
    spacing: 6
    // Synchronizes backend volume updates without interrupting dragging.
    // Ignores outdated values until the requested volume is confirmed.
    onVolumeChanged: {
        if (volumeSlider.pressed)
            return ;

        if (waitingForUpdate) {
            if (volume === requestedVolume) {
                waitingForUpdate = false;
                requestedVolume = -1;
            } else {
                return ;
            }
        }
        volumeSlider.value = volume;
    }

    // Displays the title and current volume percentage.
    RowLayout {
        Layout.fillWidth: true

        // Displays the volume control title.
        Common.CustomText {
            text: root.title
            variant: "caption"
        }

        // Separates the title from the percentage.
        Item {
            Layout.fillWidth: true
        }

        // Displays the current slider percentage.
        Common.CustomText {
            text: Math.round(volumeSlider.value) + "%"
            color: root.muted ? root.mutedColor : root.accent
            font.pixelSize: 14
            font.bold: true
        }

    }

    // Arranges the mute button and volume slider.
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        // Toggles mute through the parent component.
        Common.IconButton {
            Layout.preferredWidth: 34
            Layout.preferredHeight: 34
            icon: root.muted ? root.mutedIcon : root.icon
            iconSize: 18
            onClicked: root.muteRequested()
        }

        // Adjusts volume and sends changes to the parent.
        Common.CustomSlider {
            id: volumeSlider

            Layout.fillWidth: true
            Layout.preferredHeight: 34
            from: 0
            to: 100
            stepSize: 1
            live: true
            touchDragThreshold: 0
            // Initializes the slider with the current system volume.
            Component.onCompleted: {
                value = root.volume;
            }
            // Stores the requested volume and notifies the parent.
            onMoved: {
                const newVolume = Math.round(value);
                root.requestedVolume = newVolume;
                root.waitingForUpdate = true;
                root.volumeRequested(newVolume);
            }
        }

    }

}
