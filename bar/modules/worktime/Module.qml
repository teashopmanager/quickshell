import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.."
import "../../components"
/**
 * worktime/Module.qml
 * ------------------------------------------------------------
 * worktime: how long you have worked on each project today.
 *
 * Counts a minute for a project when the focused window is inside its repo
 * (kitty, Neovim, VS Code ...) and you are not away. Uses BarProject.
 *   hover        card with today's projects and the last 7 days
 *   right click  open state/worktime.json
 * Saved in state/worktime.json, one entry per day, kept for 14 days.
 * Variants (edit mode): Project (iv1351 1h 15m), Today (all projects).
 *
 * HOW TO MODIFY:
 *   awaySeconds: no keyboard or mouse for this long = not counted.
 *   keepDays: how many days are kept in the file.
 *
 * Category: Development (groups it in edit mode's Add plugin list)
 */
BarModule {
    id: root

    // Own color in colored looks (edit mode can change it).
    tint: "sky"
    readonly property int awaySeconds: 300
    readonly property int keepDays: 14
    readonly property string path: Quickshell.env("HOME") + "/.config/quickshell/state/worktime.json"
    // {"2026-12-02": {"iv1351": 75, "quickshell": 40}, ...} in minutes.
    property var days: ({
    })
    property bool loaded: false
    property string today: root.dateKey(new Date())
    readonly property var todayList: root.listFor(root.days[root.today] || {
    })
    readonly property int todayTotal: root.sum(root.todayList)
    readonly property int projectToday: (root.days[root.today] || {
    })[BarProject.name] || 0

    // Date -> "2026-12-02" in local time.
    function dateKey(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }

    // 75 -> "1h 15m", 40 -> "40m".
    function time(minutes) {
        return minutes >= 60 ? Math.floor(minutes / 60) + "h " + minutes % 60 + "m" : minutes + "m";
    }

    // {"a": 5, "b": 9} -> [{name: "b", minutes: 9}, {name: "a", minutes: 5}].
    function listFor(day) {
        return Object.keys(day).map((name) => {
            return {
                "name": name,
                "minutes": day[name]
            };
        }).sort((a, b) => {
            return b.minutes - a.minutes;
        });
    }

    function sum(list) {
        return list.reduce((total, p) => {
            return total + p.minutes;
        }, 0);
    }

    // Minutes per project over the last 7 days (today included).
    function week() {
        const totals = {
        };
        for (let i = 0; i < 7; i++) {
            const d = new Date();
            d.setDate(d.getDate() - i);
            const day = root.days[root.dateKey(d)] || {
            };
            for (const name in day) totals[name] = (totals[name] || 0) + day[name]
        }
        return root.listFor(totals);
    }

    // One more minute for the current project, then save.
    function tick() {
        root.today = root.dateKey(new Date());
        if (!root.loaded || !BarProject.focused || BarProject.name === "" || idle.isIdle)
            return ;

        const copy = JSON.parse(JSON.stringify(root.days));
        const day = copy[root.today] || {
        };
        day[BarProject.name] = (day[BarProject.name] || 0) + 1;
        copy[root.today] = day;
        // Forget days older than keepDays.
        const oldest = new Date();
        oldest.setDate(oldest.getDate() - root.keepDays);
        const cut = root.dateKey(oldest);
        for (const key of Object.keys(copy)) {
            if (key < cut)
                delete copy[key];

        }
        root.days = copy;
        file.setText(JSON.stringify(copy, null, 2) + "\n");
    }

    variants: ["project", "today"]
    visible: root.todayTotal > 0 || BarProject.focused
    icon: "\u{F10D0}"
    textIcon: "work"
    label: root.variant === "today" ? root.time(root.todayTotal) : (BarProject.name !== "" ? BarProject.name + " " : "") + root.time(root.projectToday)
    maxLabelWidth: 200
    clickable: true
    onClicked: (mouse) => {
        if (mouse.button === Qt.RightButton)
            Quickshell.execDetached(["xdg-open", root.path]);

    }
    Component.onCompleted: BarProject.use()
    Component.onDestruction: BarProject.release()

    // Away = no input for awaySeconds (or the screen is locked).
    IdleMonitor {
        id: idle

        timeout: root.awaySeconds
        respectInhibitors: false
    }

    FileView {
        id: file

        path: root.path
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                const data = JSON.parse(file.text());
                root.days = data && typeof data === "object" ? data : {
                };
            } catch (error) {
                console.warn("worktime: state/worktime.json is not valid JSON:", error);
            }
            root.loaded = true;
        }
        // No file yet: start empty.
        onLoadFailed: root.loaded = true
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.tick()
    }

    popout: Component {
        Column {
            spacing: 2

            Repeater {
                model: root.todayList

                delegate: PopoutRow {
                    required property var modelData

                    name: modelData.name
                    value: root.time(modelData.minutes)
                    valueColor: modelData.name === BarProject.name ? BarColors.accent : BarColors.foreground
                }

            }

            PopoutRow {
                name: "Today"
                value: root.time(root.todayTotal)
                valueColor: BarColors.muted
            }

            PopoutRow {
                name: "Last 7 days"
                value: root.time(root.sum(root.week())) + (root.week().length > 0 ? "  ·  most " + root.week()[0].name : "")
                valueColor: BarColors.muted
            }

        }

    }

}
