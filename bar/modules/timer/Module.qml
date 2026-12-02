import QtQuick
import Quickshell
import "../.."
import "../../components"
/**
 * timer/Module.qml
 * ------------------------------------------------------------
 * timer: a countdown, e.g. a 25 minute pomodoro.
 *   left click   start / pause (when done: back to the start)
 *   right click  reset
 *   scroll       ±5 minutes (±1 under 10 minutes)
 *   hover        card with the time left and when it ends
 * When the time is up it sends a notification and pulses until clicked.
 * Has a value, so Display › Ring shows the time left as a ring.
 * Variants (edit mode): Countdown (18:42), Minutes (19m).
 *
 * HOW TO MODIFY:
 *   The start time: Control Menu › Style › Bar › Plugin settings › Timer
 *   ("timerMinutes": 25 in state/bar.json).
 *
 * Category: Time and weather (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Edit mode › Settings opens these (Control Menu).
    settingsRoute: "style.bar.plugin-settings.timer"
    // Own color in colored looks (edit mode can change it).
    tint: "orange"
    readonly property int startMinutes: BarStyle.timerMinutes
    // Seconds the countdown starts from, and seconds left.
    property int total: root.startMinutes * 60
    property int remaining: root.total
    property bool running: false
    property bool done: false
    // When it reaches 0 (ms since 1970), so the time stays right while the
    // computer is busy or asleep.
    property real endsAt: 0

    // 1122 -> "18:42", 3723 -> "1:02:03".
    function clock(seconds) {
        const h = Math.floor(seconds / 3600);
        const m = Math.floor(seconds % 3600 / 60);
        const s = seconds % 60;
        const pad = (v) => {
            return String(v).padStart(2, "0");
        };
        return (h > 0 ? h + ":" + pad(m) : pad(m)) + ":" + pad(s);
    }

    function start() {
        if (root.remaining <= 0)
            root.reset();

        root.endsAt = Date.now() + root.remaining * 1000;
        root.running = true;
        root.done = false;
    }

    function pause() {
        root.running = false;
    }

    function reset() {
        root.running = false;
        root.done = false;
        root.total = root.startMinutes * 60;
        root.remaining = root.total;
    }

    // Adds minutes (negative = fewer) while it isn't running.
    function adjust(minutes) {
        if (root.running)
            return ;

        root.total = Math.max(60, Math.min(6 * 3600, root.total + minutes * 60));
        root.remaining = root.total;
        root.done = false;
    }

    variants: ["countdown", "minutes"]
    icon: root.done ? "\u{F0020}" : root.running ? "\u{F051F}" : "\u{F051B}"
    textIcon: "tmr"
    label: root.done ? "done" : root.variant === "minutes" ? Math.ceil(root.remaining / 60) + "m" : root.clock(root.remaining)
    // Time left, 0-1: a ring empties while it runs.
    value: root.total > 0 ? root.remaining / root.total : 0
    pulse: root.done
    pulseLabel: "Pulse when done"
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton)
            root.reset();
        else if (mouse.button === Qt.LeftButton)
            root.done ? root.reset() : root.running ? root.pause() : root.start();
    }
    onScrolled: (delta) => {
        const step = root.total < 600 || (root.total === 600 && delta < 0) ? 1 : 5;
        root.adjust(delta > 0 ? step : -step);
    }

    // Ticks only while running.
    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: {
            root.remaining = Math.max(0, Math.round((root.endsAt - Date.now()) / 1000));
            if (root.remaining === 0) {
                root.running = false;
                root.done = true;
                Quickshell.execDetached(["notify-send", "-a", "Quickshell", "-u", "critical", "-h", "string:x-quickshell-glyph:\u{F0020}", "Time is up", root.clock(root.total) + " timer"]);
            }
        }
    }

    popout: Component {
        Column {
            spacing: 2

            PopoutRow {
                name: "Timer"
                value: root.done ? "done" : root.running ? "running" : root.remaining < root.total ? "paused" : "ready"
            }

            PopoutRow {
                name: "Left"
                value: root.clock(root.remaining) + " of " + root.clock(root.total)
            }

            PopoutRow {
                visible: root.running
                name: "Ends at"
                value: Qt.formatTime(new Date(root.endsAt), "HH:mm")
            }

            PopoutRow {
                name: "Click / scroll"
                value: "start, pause / ±5 min"
                valueColor: BarColors.muted
            }

        }

    }

}
