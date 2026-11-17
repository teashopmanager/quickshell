/**
 * ApplicationVolumeControl.qml
 * ------------------------------------------------------------
 * Displays volume and mute controls for an individual application
 * audio stream using the shared VolumeControl component.
 *
 * Shows the currently playing media title when an MPRIS player
 * can be safely associated with the audio stream.
 *
 * HOW TO MODIFY:
 * - Change the application label through applicationName.
 * - Change the fallback subtitle in mediaDescription.
 * - Modify the default audio icons below.
 * - Customize the slider in VolumeControl.qml.
 * - To extend it:
 *     1. Add more stream metadata in audio_backend.py.
 *     2. Expose additional metadata through AudioService.qml.
 *     3. Improve media-to-stream matching when reliable identifiers
 *        become available.
 *
 * NOTE:
 * - VolumeControl is imported as AudioParts (its own folder) on purpose:
 *   Quickshell sometimes misses same-folder types ("is not a type").
 * - MPRIS does not provide a reliable direct mapping to PipeWire
 *   streams. Media titles are displayed only when the application
 *   has exactly one audio stream and one matching MPRIS player.
 */

import QtQuick
import "../../../../../appearance" as Style
import QtQuick.Layouts
import "." as AudioParts

Item {
    id: root

    // Contains information about the application audio stream.
    required property var application
    // Provides audio state, actions and MPRIS metadata.
    required property var audio
    // Identifies the application audio stream.
    readonly property var streamId: root.application ? root.application.id : -1
    // Displays the application name or a fallback label.
    readonly property string applicationName: root.application && root.application.name ? String(root.application.name) : "Unknown application"
    // Provides the current application volume percentage.
    readonly property int applicationVolume: root.application && root.application.volume !== undefined ? Number(root.application.volume) : 0
    // Indicates whether the application audio stream is muted.
    readonly property bool applicationMuted: root.application ? Boolean(root.application.muted) : false
    // Normalizes the application name for MPRIS matching.
    readonly property string normalizedApplicationName: root.applicationName.toLowerCase()
    // Finds a matching MPRIS player when the association is unambiguous.
    readonly property var matchingMediaPlayer: {
        var applications = root.audio.applications || [];
        var players = root.audio.mediaPlayers || [];
        var applicationCount = 0;
        var matchingPlayers = [];
        // Counts audio streams belonging to the same application.
        for (var i = 0; i < applications.length; i++) {
            var application = applications[i];
            if (String(application.name || "").toLowerCase() === root.normalizedApplicationName)
                applicationCount++;

        }
        // Multiple streams cannot be mapped reliably using only MPRIS.
        if (applicationCount !== 1)
            return null;

        // Finds MPRIS players belonging to the application.
        for (var j = 0; j < players.length; j++) {
            var player = players[j];
            var playerName = String(player.name || "").toLowerCase();
            if (playerName === root.normalizedApplicationName)
                matchingPlayers.push(player);

        }
        // Only one matching player is considered unambiguous.
        return matchingPlayers.length === 1 ? matchingPlayers[0] : null;
    }
    // Displays the media title and artist when available.
    readonly property string mediaDescription: {
        var player = root.matchingMediaPlayer;
        if (!player || !player.title)
            return "Unknown media";

        var description = String(player.title);
        if (player.artist)
            description += " · " + String(player.artist);

        return description;
    }

    implicitWidth: content.implicitWidth
    implicitHeight: content.implicitHeight

    // Groups the volume control and media information.
    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 4

        // Displays the application's volume slider and mute button.
        AudioParts.VolumeControl {
            id: volumeControl

            Layout.fillWidth: true
            title: root.applicationName
            volume: root.applicationVolume
            muted: root.applicationMuted
            // Nerd Font icons for application audio.
            icon: "󰕾"
            mutedIcon: "󰝟"
            // Sends volume changes to AudioService for this stream.
            onVolumeRequested: function(value) {
                if (root.streamId === -1)
                    return ;

                root.audio.setApplicationVolume(root.streamId, value);
            }
            // Toggles mute for this application stream.
            onMuteRequested: {
                if (root.streamId === -1)
                    return ;

                root.audio.toggleApplicationMute(root.streamId);
            }
        }

        // Displays the media title directly below the volume control.
        Text {
            Layout.fillWidth: true
            text: root.mediaDescription
            font.pixelSize: 11
            color: Style.Theme.textSecondary
            elide: Text.ElideRight
        }

    }

}
