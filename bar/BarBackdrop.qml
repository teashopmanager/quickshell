/**
 * BarBackdrop.qml
 * ------------------------------------------------------------
 * The wallpaper's colors behind the bar, so groups without a background
 * can pick a readable text color (BarGroup uses colorAt()).
 *
 * scripts/wallpaper_strip.py averages the wallpaper under the bar into
 * `buckets` pieces per screen. It runs:
 *   - when the shell starts
 *   - when state/wallpaper.json changes (a new wallpaper)
 *   - when the bar moves or changes thickness
 *   - on  qs ipc call barbackdrop refresh   (e.g. after setting a
 *     wallpaper some other way)
 *
 * Needs Pillow:  sudo pacman -S python-pillow
 * Without it (or without swww/awww), colors stay empty and groups use
 * the bar's own color, like before.
 */
import QtQuick
import Quickshell
import Quickshell.Io
pragma Singleton

Singleton {
    id: root

    // Pieces along the bar. More = more precise, a bit slower.
    readonly property int buckets: 48
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/bar/scripts/wallpaper_strip.py"
    // Screen name -> list of "#rrggbb", one per piece.
    property var colors: ({
    })

    // Average wallpaper color between two points along the bar, as
    // fractions of its length (0 = left/top, 1 = right/bottom).
    // Returns null when the wallpaper is not known.
    function colorAt(screenName, start, end) {
        const list = root.colors[screenName];
        if (!list || list.length === 0)
            return null;

        const first = Math.max(0, Math.min(list.length - 1, Math.floor(start * list.length)));
        const last = Math.max(first, Math.min(list.length - 1, Math.ceil(end * list.length) - 1));
        let r = 0;
        let g = 0;
        let b = 0;
        for (let i = first; i <= last; i++) {
            const c = Qt.darker(list[i], 1);
            r += c.r;
            g += c.g;
            b += c.b;
        }
        const count = last - first + 1;
        return Qt.rgba(r / count, g / count, b / count, 1);
    }

    // Samples the wallpaper again (a short delay lets swww finish its transition).
    function refresh() {
        delay.restart();
    }

    Component.onCompleted: root.refresh()

    Timer {
        id: delay

        interval: 800
        onTriggered: {
            if (!sampler.running)
                sampler.running = true;

        }
    }

    Process {
        id: sampler

        command: ["python3", root.script, BarStyle.position, String(BarStyle.thickness), String(root.buckets)]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.colors = JSON.parse(text || "{}");
                } catch (error) {
                    console.warn("BarBackdrop: could not read wallpaper_strip.py output:", error);
                }
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    console.warn("BarBackdrop:", text.trim());

            }
        }
    }

    // The last "awww query" output, to notice a new wallpaper.
    property string lastQuery: ""

    // Asks awww (or swww) which wallpaper is shown; samples again only if it changed.
    // Works however the wallpaper is changed (picker, script, awww img).
    Process {
        id: watcher

        command: ["sh", "-c", "awww query 2>/dev/null || swww query 2>/dev/null"]

        stdout: StdioCollector {
            onStreamFinished: {
                if (text !== root.lastQuery) {
                    root.lastQuery = text;
                    root.refresh();
                }
            }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            if (!watcher.running)
                watcher.running = true;

        }
    }

    // A new wallpaper is saved here by the wallpaper picker.
    FileView {
        path: Quickshell.env("HOME") + "/.config/quickshell/state/wallpaper.json"
        watchChanges: true
        printErrors: false
        onFileChanged: root.refresh()
    }

    // The strip moves with the bar.
    Connections {
        function onPositionChanged() {
            root.refresh();
        }

        function onThicknessChanged() {
            root.refresh();
        }

        target: BarStyle
    }

    // qs ipc call barbackdrop refresh
    IpcHandler {
        function refresh(): void {
            root.refresh();
        }

        target: "barbackdrop"
    }

}
