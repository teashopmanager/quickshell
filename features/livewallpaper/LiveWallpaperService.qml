pragma Singleton

/**
 * LiveWallpaperService.qml
 * ------------------------------------------------------------
 * Which video plays as the background, shared by LiveWallpaper.qml (the
 * windows) and Control Menu › Style › Background › Live.
 *
 * RESPONSIBILITY:
 * - Lists the videos in ~/.config/quickshell/wallpapers/live with a
 *   thumbnail each (list-videos.sh, thumbnails cached in
 *   ~/.cache/quickshell/live-thumbs).
 * - Reads and writes state/livewallpaper.json (watched, edits apply at once).
 * - IPC "livewallpaper": set <file name or path>, off, get.
 *
 * HOW TO MODIFY:
 * - ADD A LIVE WALLPAPER: put an .mp4, .webm, .mkv or .mov file in
 *   ~/.config/quickshell/wallpapers/live; it shows up next time the
 *   Control Menu opens.
 * - KEEP IT PLAYING UNDER WINDOWS: "pauseWithWindows": false.
 * - WITH SOUND: "muted": false.
 *
 * NOTE:
 * - When it is off, the awww wallpaper shows as usual.
 * - Playing needs qt6-multimedia and qt6-multimedia-ffmpeg; thumbnails need
 *   ffmpeg.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // The video playing, "" = off.
    property string file: ""
    property bool pauseWithWindows: true
    property bool muted: true
    // Every video: path, name (without extension) and thumb ("" = none).
    property var videos: []
    readonly property bool active: root.file !== ""
    readonly property string folder: Quickshell.env("HOME") + "/.config/quickshell/wallpapers/live"
    readonly property string stateFile: Quickshell.env("HOME") + "/.config/quickshell/state/livewallpaper.json"

    // Returns the file name without folder and extension.
    function name(path) {
        return path.split("/").pop().replace(/\.[^.]+$/, "");
    }

    // Plays a video as the background ("" = off). Takes a path or just a
    // file name in the live folder.
    function set(file) {
        if (file !== "" && !file.startsWith("/"))
            file = root.folder + "/" + file;

        root.file = file;
        settings.setText(JSON.stringify({
            "file": file,
            "pauseWithWindows": root.pauseWithWindows,
            "muted": root.muted
        }, null, 2) + "\n");
    }

    function off() {
        if (root.active)
            root.set("");
    }

    // Lists the videos again (called when the Control Menu opens).
    function refresh() {
        if (!lister.running)
            lister.running = true;
    }

    function apply(text) {
        let data = {};
        try {
            data = JSON.parse(text || "{}");
        } catch (e) {
            console.warn("LiveWallpaper: livewallpaper.json is not valid JSON:", e);
        }
        root.file = data.file ?? "";
        root.pauseWithWindows = data.pauseWithWindows ?? true;
        root.muted = data.muted ?? true;
    }

    Component.onCompleted: refresh()

    FileView {
        id: settings

        path: root.stateFile
        watchChanges: true
        atomicWrites: false
        printErrors: false
        onLoaded: root.apply(settings.text())
        onFileChanged: reload()
        onLoadFailed: root.apply("{}")
    }

    Process {
        id: lister

        command: ["bash", Qt.resolvedUrl("list-videos.sh").toString().replace("file://", "")]

        stdout: StdioCollector {
            onStreamFinished: {
                root.videos = text.split("\n").filter((line) => {
                    return line !== "";
                }).map((line) => {
                    const parts = line.split("\t");
                    return {
                        "path": parts[0],
                        "thumb": parts[1] || "",
                        "name": root.name(parts[0])
                    };
                });
            }
        }

    }

    IpcHandler {
        target: "livewallpaper"

        // Plays a video, e.g. set rain.mp4 (a file in the live folder).
        function set(file: string): void {
            root.set(file);
        }

        // Back to the normal wallpaper.
        function off(): void {
            root.set("");
        }

        function get(): string {
            return root.file;
        }
    }

}
