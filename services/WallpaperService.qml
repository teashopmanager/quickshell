pragma Singleton

/**
 * WallpaperService.qml
 * ------------------------------------------------------------
 * Lists the wallpapers, tells which one is shown and sets a new one through
 * awww (swww's new name; swww is still tried if awww is missing).
 *
 * HOW TO MODIFY:
 * - Change wallpaperDir to use another folder.
 * - CHANGE THE TRANSITION: transition.type, transition.duration, transition.fps
 *   and optionally transition.bezier or transition.step in state/wallpaper.json.
 * - CHANGE HOW THE IMAGE FILLS THE SCREEN: appearance.scaling in
 *   state/wallpaper.json (crop, fit, stretch or no).
 * - SLIDESHOW: slideshow.enabled, slideshow.minutes (0.5 = 30 seconds) and
 *   slideshow.random (true = random, false = in name order) in
 *   state/wallpaper.json, or
 *   Control Menu › Style › Background › Slideshow.
 * - NEXT WALLPAPER FROM A KEYBIND: qs ipc call wallpaper next
 *
 * NOTE:
 * - state/wallpaper.json is read live; a change applies to the next wallpaper.
 * - Transition types: none, simple, fade, left, right, top, bottom, wipe,
 *   wave, grow, center, any, outer, random (awww img --help).
 *   duration does nothing for simple, which uses step instead.
 * - brightness, dimming and blur in wallpaper.json are not used here;
 *   awww has no such options.
 * - setSetting() writes wallpaper.json, so the Control Menu changes are
 *   saved and survive a restart.
 * - wallpapers holds absolute paths of jpg, jpeg, png and webp files.
 * - current is the path awww reports for the first monitor.
 * - A failed awww call shows a notification.
 */

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Folder with the wallpaper images.
    property string wallpaperDir: Quickshell.env("HOME") + "/.config/quickshell/wallpapers/images"
    readonly property string settingsPath: Quickshell.env("HOME") + "/.config/quickshell/state/wallpaper.json"
    // Parsed state/wallpaper.json (empty object until it is read).
    property var settings: ({})
    // How a new wallpaper appears; defaults when wallpaper.json says nothing.
    readonly property string transitionType: root.settings.transition?.type ?? "fade"
    readonly property real transitionDuration: root.settings.transition?.duration ?? 0.8
    readonly property int transitionFps: root.settings.transition?.fps ?? 60
    readonly property string transitionBezier: root.settings.transition?.bezier ?? ""
    readonly property int transitionStep: root.settings.transition?.step ?? 0
    readonly property string scaling: root.settings.appearance?.scaling ?? "crop"
    // Slideshow: on or off, minutes between wallpapers, random or in order.
    readonly property bool slideshowEnabled: root.settings.slideshow?.enabled ?? false
    readonly property real slideshowMinutes: root.settings.slideshow?.minutes ?? 15
    readonly property bool slideshowRandom: root.settings.slideshow?.random ?? false

    // Absolute paths of the available wallpapers, sorted by name.
    property var wallpapers: []
    // Absolute path of the wallpaper shown now.
    property string current: ""
    // The greeter reads its background here (made by scripts/sync-greeter.sh,
    // owned by you, readable by the greeter user). Every new wallpaper is
    // copied here, so the login screen follows without a sync.
    readonly property string greeterWallpaper: "/var/lib/qs-greeter/wallpaper"

    // Reloads the list and the current wallpaper.
    function refresh() {
        if (!listProcess.running)
            listProcess.running = true;

        if (!queryProcess.running)
            queryProcess.running = true;

    }

    // Wraps a value in single quotes for sh.
    function quote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function imageArgs(path) {
        const resize = ["crop", "fit", "stretch", "no"].indexOf(root.scaling) !== -1 ? root.scaling : "crop";
        let args = ["img", path, "--resize", resize, "--transition-type", root.transitionType, "--transition-duration", String(root.transitionDuration), "--transition-fps", String(root.transitionFps)];
        if (root.transitionBezier !== "")
            args = args.concat(["--transition-bezier", root.transitionBezier]);

        if (root.transitionStep > 0)
            args = args.concat(["--transition-step", String(root.transitionStep)]);

        return args;
    }

    // Sets a wallpaper on every monitor.
    function setWallpaper(path) {
        if (!path || setProcess.running)
            return ;

        const quoted = root.imageArgs(path).map(root.quote).join(" ");
        const target = root.greeterWallpaper;
        const copy = "[ -w " + root.quote(target.replace(/\/[^/]*$/, "")) + " ] && cp -f " + root.quote(path) + " " + root.quote(target);
        // awww first; swww only when awww isn't installed.
        const tool = "if command -v awww >/dev/null; then awww " + quoted + "; else swww " + quoted + "; fi";
        setProcess.command = ["sh", "-c", tool + "; status=$?; " + copy + "; exit $status"];
        root.current = path;
        setProcess.running = true;
    }

    // Changes one value in wallpaper.json and saves it,
    // e.g. setSetting("transition", "type", "wipe").
    function setSetting(group, key, value) {
        const next = JSON.parse(JSON.stringify(root.settings || {}));
        next[group] = next[group] || {};
        next[group][key] = value;
        root.settings = next;
        settingsFile.setText(JSON.stringify(next, null, 2) + "\n");
    }

    // Shows the next wallpaper: a random other one, or the next by name.
    function next() {
        const list = root.wallpapers;
        if (list.length === 0)
            return ;

        const index = list.indexOf(root.current);
        let pick;
        if (root.slideshowRandom && list.length > 1) {
            do {
                pick = Math.floor(Math.random() * list.length)
            } while (pick === index)
        } else {
            pick = (index + 1) % list.length;
        }
        root.setWallpaper(list[pick]);
    }

    // Returns the file name without folder, e.g. "avatarlandscape.jpg".
    function fileName(path) {
        return String(path || "").split("/").pop();
    }

    function readSettings(text) {
        try {
            root.settings = JSON.parse(text || "{}");
        } catch (error) {
            console.warn("WallpaperService: could not read wallpaper.json:", error);
        }
    }

    Component.onCompleted: root.refresh()

    // The slideshow; restarts when the interval changes.
    Timer {
        interval: Math.max(0.25, root.slideshowMinutes) * 60000
        running: root.slideshowEnabled && root.slideshowMinutes > 0
        repeat: true
        onTriggered: {
            // Picks up new images before choosing.
            if (!listProcess.running)
                listProcess.running = true;

            root.next();
        }
    }

    IpcHandler {
        target: "wallpaper"

        // Shows the next wallpaper (random or in order, like the slideshow).
        function next(): void {
            root.next();
        }
    }

    FileView {
        id: settingsFile

        path: root.settingsPath
        watchChanges: true
        atomicWrites: false
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readSettings(settingsFile.text())
    }

    // Lists image files in the wallpaper folder.
    Process {
        id: listProcess

        command: ["find", root.wallpaperDir, "-maxdepth", "1", "-type", "f", "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]

        stdout: StdioCollector {
            id: listOut

            onStreamFinished: {
                root.wallpapers = listOut.text.split("\n").filter((line) => {
                    return line.trim() !== "";
                }).sort((a, b) => {
                    return root.fileName(a).localeCompare(root.fileName(b));
                });
            }
        }

    }

    // Asks awww (or swww) which image is shown.
    Process {
        id: queryProcess

        command: ["sh", "-c", "awww query 2>/dev/null || swww query 2>/dev/null"]

        stdout: StdioCollector {
            id: queryOut

            onStreamFinished: {
                // e.g. "DP-1: 2560x1440, scale: 1, currently displaying: image: /path/to/img.jpg"
                const match = queryOut.text.match(/image:\s*(.+)$/m);
                if (match)
                    root.current = match[1].trim();

            }
        }

    }

    // Sets the wallpaper, then reads back what is shown; errors become a notification.
    Process {
        id: setProcess

        onExited: queryProcess.running = true

        stderr: StdioCollector {
            id: setErr

            onStreamFinished: {
                const message = setErr.text.trim();
                if (message === "")
                    return ;

                console.warn("WallpaperService:", message);
                Quickshell.execDetached(["notify-send", "Wallpaper", message]);
            }
        }

    }

}
