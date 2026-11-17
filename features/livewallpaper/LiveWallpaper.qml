/**
 * LiveWallpaper.qml
 * ------------------------------------------------------------
 * Plays a video as the desktop background, behind all windows.
 *
 * RESPONSIBILITY:
 * - One window per screen on the bottom layer, above the awww wallpaper.
 * - Pauses the video while windows are open on that screen, so it costs
 *   nothing while you work.
 *
 * HOW TO MODIFY:
 * - Choose the video in Control Menu › Style › Background › Live, or
 *     qs ipc call livewallpaper set rain.mp4
 *     qs ipc call livewallpaper off
 * - Settings (pauseWithWindows, muted) are in LiveWallpaperService.qml.
 * - FIT INSTEAD OF FILL (black bars, nothing cut off):
 *   fillMode: VideoOutput.PreserveAspectFit
 *
 * NOTE:
 * - Created in shell.qml.
 * - Needs qt6-multimedia and qt6-multimedia-ffmpeg.
 */

import QtMultimedia
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: root

    readonly property var service: LiveWallpaperService

    Variants {
        model: root.service.active ? Quickshell.screens : []

        PanelWindow {
            id: window

            required property ShellScreen modelData
            readonly property var monitor: Hyprland.monitorFor(modelData)
            // True while any window is open on this screen's workspace.
            readonly property bool covered: root.service.pauseWithWindows && (window.monitor?.activeWorkspace?.toplevels?.values?.length ?? 0) > 0

            screen: modelData
            color: "black"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "livewallpaper"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            onCoveredChanged: covered ? video.pause() : video.play()

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Clicks go through to whatever is below.
            mask: Region {
            }

            Video {
                id: video

                anchors.fill: parent
                source: "file://" + root.service.file
                loops: MediaPlayer.Infinite
                muted: root.service.muted
                fillMode: VideoOutput.PreserveAspectCrop
                Component.onCompleted: window.covered ? pause() : play()
                onSourceChanged: window.covered ? pause() : play()
                onErrorOccurred: (error, message) => {
                    console.warn("LiveWallpaper:", message, root.service.file);
                }
            }

        }

    }

}
