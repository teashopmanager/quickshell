import QtQuick
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
/**
 * lastcommand/Module.qml
 * ------------------------------------------------------------
 * lastcommand: the last long command in your terminal, running or done (✓ / ✗) and how long it took.
 *
 *   running   a spinning icon, the command and the time so far
 *   done      ✓ or ✗, the command and how long it took; shown for
 *             keepMinutes, then only the icon is left
 *   left click   hide it now (also stops the pulse after a ✗)
 *   right click  a terminal in the command's folder
 *   hover        card with the whole command, folder, exit code, time
 * A command of lastCommandNotify seconds or more sends a notification
 * when it ends (Plugin settings › Last command; 0 = never). A ✗ pulses.
 * Variants (edit mode): Command (✓ mvn package 42s), Status (✓ 42s).
 *
 * HOW TO MODIFY:
 *   Needs one line in ~/.zshrc (see lastcommand.zsh in this folder):
 *     source ~/.config/quickshell/bar/modules/lastcommand/lastcommand.zsh
 *   minSeconds: shorter commands are not shown. keepMinutes: how long a
 *   finished one stays. terminal: what right click opens.
 *
 * NOTE: it only reads ${XDG_RUNTIME_DIR}/qs-lastcommand when the hook
 * writes it (file watch); a timer runs only while a command runs.
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "green"
    // Edit mode › Settings opens these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.last-command"
    readonly property string file: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-lastcommand"
    readonly property string terminal: "kitty"
    readonly property int minSeconds: 3
    readonly property int keepMinutes: 10
    // From the file: is it running, its exit code, seconds it took, when it
    // started (running) or ended (done, epoch seconds), folder and command.
    property bool running: false
    property int code: 0
    property int seconds: 0
    property real at: 0
    property string folder: ""
    property string command: ""
    // Seconds since 1970 now (updated by the timer).
    property real now: Date.now() / 1000
    // Hidden with a click until the next command.
    property bool dismissed: false
    // The first read is old news: no notification for it.
    property bool loaded: false
    readonly property int elapsed: root.running ? Math.max(0, Math.round(root.now - root.at)) : root.seconds
    // Something worth showing: a long command running or recently done.
    readonly property bool active: !root.dismissed && root.command !== "" && (root.running ? root.elapsed >= root.minSeconds : root.seconds >= root.minSeconds && root.now - root.at < root.keepMinutes * 60)
    readonly property bool failed: !root.running && root.code !== 0

    // 42 -> "42s", 125 -> "2m 5s", 3720 -> "1h 2m".
    function duration(s) {
        if (s < 60)
            return s + "s";

        if (s < 3600)
            return Math.floor(s / 60) + "m " + s % 60 + "s";

        return Math.floor(s / 3600) + "h " + Math.floor(s % 3600 / 60) + "m";
    }

    // "mvn package -q" -> "mvn package -q", long ones cut at 22 characters.
    function short(text) {
        return text.length > 22 ? text.slice(0, 22) + "…" : text;
    }

    // One line: running|<code>  <seconds>  <epoch>  <folder>  <command>.
    function parse(text) {
        const f = text.replace(/\n$/, "").split("\t");
        if (f.length < 5)
            return ;

        const wasRunning = root.running;
        const sameCommand = f.slice(4).join("\t") === root.command;
        root.running = f[0] === "running";
        root.code = root.running ? 0 : parseInt(f[0]) || 0;
        root.seconds = parseInt(f[1]) || 0;
        root.at = parseFloat(f[2]) || 0;
        root.folder = f[3];
        root.command = f.slice(4).join("\t");
        root.now = Date.now() / 1000;
        root.dismissed = false;
        // A long command just ended: tell.
        const limit = BarStyle.lastCommandNotify;
        if (root.loaded && wasRunning && sameCommand && !root.running && limit > 0 && root.seconds >= limit)
            Quickshell.execDetached(["notify-send", "-a", "Terminal", "-h", "string:x-quickshell-glyph:" + (root.failed ? "\u{F0156}" : "\u{F012C}"), (root.failed ? "Failed: " : "Done: ") + root.short(root.command), root.duration(root.seconds) + (root.failed ? "  ·  exit code " + root.code : "")]);

        root.loaded = true;
    }

    variants: ["command", "status"]
    icon: !root.active ? "\u{F018D}" : root.running ? "\u{F06B0}" : root.failed ? "\u{F0156}" : "\u{F012C}"
    iconColor: !root.active ? BarColors.muted : root.running ? tintColor : root.failed ? BarColors.error : BarColors.success
    textIcon: "cmd"
    label: !root.active ? "" : (root.variant === "command" ? root.short(root.command) + " " : "") + root.duration(root.elapsed)
    pulse: root.active && root.failed
    pulseLabel: "Pulse after a failed command"
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.LeftButton)
            root.dismissed = true;
        else if (mouse.button === Qt.RightButton && root.folder !== "")
            Quickshell.execDetached([root.terminal, "--directory", root.folder]);
    }

    // Read when the hook writes the file.
    FileView {
        id: view

        path: root.file
        watchChanges: true
        printErrors: false
        onFileChanged: view.reload()
        onLoaded: root.parse(view.text())
        // No file yet (after a reboot, before the first command): a missing
        // file can't be watched, so look again until the hook creates it.
        onLoadFailed: retry.start()
    }

    Timer {
        id: retry

        interval: 3000
        onTriggered: view.reload()
    }

    // Every second while running; every 30 s to let a finished one go.
    Timer {
        interval: root.running ? 1000 : 30000
        running: root.command !== "" && (root.running || root.active)
        repeat: true
        onTriggered: root.now = Date.now() / 1000
    }

    popout: Component {
        Column {
            spacing: 2

            Text {
                width: 300
                text: root.command !== "" ? root.command : "Nothing yet. Add the hook to ~/.zshrc (see lastcommand.zsh)."
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 4
                elide: Text.ElideRight
                color: BarColors.foreground
                font.family: BarStyle.font
                font.pixelSize: BarStyle.fontSize - 1
            }

            PopoutRow {
                visible: root.command !== ""
                name: "Result"
                value: root.running ? "running" : root.code === 0 ? "✓ done" : "✗ exit code " + root.code
                valueColor: root.running ? BarColors.foreground : root.failed ? BarColors.error : BarColors.success
            }

            PopoutRow {
                visible: root.command !== ""
                name: root.running ? "Running for" : "Took"
                value: root.duration(root.elapsed)
            }

            PopoutRow {
                visible: !root.running && root.at > 0
                name: "Ended"
                value: Qt.formatTime(new Date(root.at * 1000), "HH:mm")
            }

            PopoutRow {
                visible: root.folder !== ""
                name: "Folder"
                value: root.folder.replace(Quickshell.env("HOME"), "~")
                valueColor: BarColors.muted
            }

        }

    }

}
