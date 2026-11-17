/**
 * SystemMonitor.qml
 * ------------------------------------------------------------
 * A large window with two tabs, your own btop, nvtop and task manager:
 *   Processes   - programs grouped (Brave with all its helpers), search,
 *                 sort by CPU, memory or GPU, end or force kill, details.
 *                 Pause, resume and priority. Alt+T shows a process tree.
 *   Performance - CPU and GPU side by side (usage, temperature, clocks,
 *                 video decode and encode, VRAM, power, load), plus
 *                 memory, network, disk (space and speed), battery
 *                 (power, health, cycles) and every sensor.
 *
 * RESPONSIBILITY:
 * - Runs sysmon.py only while the window is open (one JSON line a second).
 * - Keeps the last 60 seconds for the graphs.
 * - IPC "sysmon": open, toggle, close, processes, performance.
 *
 * HOW TO MODIFY:
 * - WINDOW SIZE: widthShare and heightShare (part of the screen).
 * - COLORS OF CPU, GPU, ...: the *Color properties (theme color names).
 * - ANOTHER VALUE: add it in sysmon.py, then show root.sample.<name> here.
 * - Keys are listed in the KeyHints at the bottom of each tab.
 *
 * NOTE:
 * - Created in shell.qml. Control Menu › Trigger › System tools › System
 *   monitor opens it with qs ipc call sysmon processes.
 * - Filters: Apps = programs with a window, Mine = all your processes,
 *   System = processes of other users (root, ...). Ending those needs root
 *   and shows an error notification.
 * - CPU % is of the whole machine (all cores = 100 %).
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root

    // Part of the screen the window covers.
    property real widthShare: 0.82
    property real heightShare: 0.84
    // Theme color names (Theme.named).
    property string cpuColor: "blue"
    property string gpuColor: "magenta"
    property string decodeColor: "green"
    property string memoryColor: "cyan"
    property string diskColor: "orange"
    property string powerColor: "red"
    // Where Left goes back to in the Control Menu.
    property string backRoute: "trigger.system-tools"
    // How many seconds the graphs show.
    readonly property int historyLength: 60

    // "processes" or "performance".
    property string tab: "processes"
    // "apps", "mine" or "system".
    property string filter: "apps"
    // "cpu", "memory" or "gpu".
    property string sortBy: "cpu"
    property string query: ""
    // The latest line from sysmon.py.
    property var sample: ({})
    // true: every process as a tree (who started whom), not grouped.
    property bool tree: false
    property var cpuHistory: []
    property var netRxHistory: []
    property var netTxHistory: []
    property var diskReadHistory: []
    property var diskWriteHistory: []
    property var gpuHistory: []
    property var decodeHistory: []
    // CPU history per program, for the details panel.
    property var appHistory: ({})
    // Groups that are expanded, by program name.
    property var expanded: ({})
    // "g:<program>" or "p:<pid>", kept when the list refreshes.
    property string selectedKey: ""
    property int selectedIndex: 0

    readonly property var monitor: Hyprland.focusedMonitor
    readonly property int screenWidth: root.monitor ? Math.round(root.monitor.width / (root.monitor.scale || 1)) : 1440
    readonly property int screenHeight: root.monitor ? Math.round(root.monitor.height / (root.monitor.scale || 1)) : 900

    // Programs grouped and filtered, sorted by sortBy.
    readonly property var groups: {
        const all = root.sample.processes || [];
        const withWindow = {};
        for (const p of all)
            if (p.window)
                withWindow[p.program] = true;

        const keep = (p) => {
            if (root.filter === "apps")
                return p.mine && withWindow[p.program] === true;

            if (root.filter === "mine")
                return p.mine;

            return !p.mine;
        };
        const byProgram = {};
        for (const p of all) {
            if (!keep(p))
                continue;

            const g = byProgram[p.program] || (byProgram[p.program] = {
                "key": "g:" + p.program,
                "program": p.program,
                "members": [],
                "cpu": 0,
                "memory": 0,
                "gpu": 0,
                "decode": 0,
                "encode": 0,
                "vram": 0,
                "threads": 0,
                "ioRead": 0,
                "ioWrite": 0
            });
            g.members.push(p);
            g.cpu += p.cpu;
            g.memory += p.memory;
            g.gpu += p.gpu;
            g.decode += p.decode;
            g.encode += p.encode || 0;
            g.vram += p.vram;
            g.threads += p.threads || 0;
            g.ioRead += p.ioRead || 0;
            g.ioWrite += p.ioWrite || 0;
        }
        const words = root.query.toLowerCase().split(/\s+/).filter((w) => {
            return w !== "";
        });
        const value = (x) => {
            return root.sortBy === "memory" ? x.memory : root.sortBy === "gpu" ? x.gpu : x.cpu;
        };
        const list = Object.values(byProgram).filter((g) => {
            if (words.length === 0)
                return true;

            const haystack = (root.appName(g.program) + " " + g.program + " " + g.members.map((m) => {
                return m.command;
            }).join(" ")).toLowerCase();
            return words.every((w) => {
                return haystack.includes(w);
            });
        });
        for (const g of list) {
            g.members.sort((a, b) => {
                return value(b) - value(a) || a.pid - b.pid;
            });
            // The main process: the one with a window, else the oldest.
            g.main = g.members.find((m) => {
                return m.window;
            }) || g.members.reduce((a, b) => {
                return b.started < a.started ? b : a;
            });
            g.paused = g.members.every((m) => {
                return m.state === "T";
            });
        }
        return list.sort((a, b) => {
            return value(b) - value(a) || a.program.localeCompare(b.program);
        });
    }
    // Number of programs under each filter, shown on the filter chips.
    readonly property var filterCounts: {
        const all = root.sample.processes || [];
        const withWindow = {};
        for (const p of all)
            if (p.window)
                withWindow[p.program] = true;

        const sets = {
            "apps": {},
            "mine": {},
            "system": {}
        };
        for (const p of all) {
            if (!p.mine) {
                sets.system[p.program] = true;
                continue;
            }
            sets.mine[p.program] = true;
            if (withWindow[p.program])
                sets.apps[p.program] = true;

        }
        return {
            "apps": Object.keys(sets.apps).length,
            "mine": Object.keys(sets.mine).length,
            "system": Object.keys(sets.system).length
        };
    }
    // What the list shows: groups, and the processes of expanded groups.
    readonly property var rows: {
        const out = [];
        if (root.tree)
            return root.treeRows();

        for (const g of root.groups) {
            out.push({
                "kind": "group",
                "key": g.key,
                "group": g
            });
            if (root.expanded[g.program] && g.members.length > 1)
                for (const m of g.members) out.push({
                "kind": "process",
                "key": "p:" + m.pid,
                "group": g,
                "process": m
            })

        }
        return out;
    }
    readonly property var selectedRow: root.rows[root.selectedIndex] || null
    readonly property var selectedGroup: root.selectedRow ? root.selectedRow.group : null

    signal backRequested()

    function open(tab) {
        if (tab === "processes" || tab === "performance")
            root.tab = tab;

        searchInput.text = "";
        popup.open();
        root.focusTab();
    }

    function close() {
        popup.close();
    }

    function toggle(tab) {
        if (popup.isOpen && (!tab || tab === root.tab))
            root.close();
        else
            root.open(tab);
    }

    function switchTab() {
        root.tab = root.tab === "processes" ? "performance" : "processes";
        root.focusTab();
    }

    function focusTab() {
        if (root.tab === "processes")
            processKeys.forceActiveFocus();
        else
            performanceKeys.forceActiveFocus();
    }

    // Keys while the process list has the keyboard.
    function listKey(event) {
        const alt = event.modifiers & Qt.AltModifier;
        const ctrl = event.modifiers & Qt.ControlModifier;
        const shift = event.modifiers & Qt.ShiftModifier;
        const key = event.key;
        if (alt && (key === Qt.Key_Up || key === Qt.Key_Down))
            root.changePriority(key === Qt.Key_Down ? 5 : -5);
        else if (key === Qt.Key_Down || (ctrl && key === Qt.Key_N))
            root.select(root.selectedIndex + 1);
        else if (key === Qt.Key_Up || (ctrl && key === Qt.Key_P))
            root.select(root.selectedIndex - 1);
        else if (key === Qt.Key_PageDown)
            root.select(root.selectedIndex + 10);
        else if (key === Qt.Key_PageUp)
            root.select(root.selectedIndex - 10);
        else if (key === Qt.Key_Home)
            root.select(0);
        else if (key === Qt.Key_End)
            root.select(root.rows.length - 1);
        else if (key === Qt.Key_Right)
            root.expandSelected();
        else if (key === Qt.Key_Left)
            root.collapseSelected();
        else if (key === Qt.Key_Return || key === Qt.Key_Enter)
            root.toggleSelected();
        else if (key === Qt.Key_Delete)
            root.stop(shift ? "KILL" : "TERM");
        else if (key === Qt.Key_Tab || key === Qt.Key_Backtab)
            root.switchTab();
        else if (key === Qt.Key_Escape && root.query !== "")
            searchInput.text = "";
        else if (key === Qt.Key_Escape)
            root.close();
        else if (key === Qt.Key_Slash)
            searchInput.forceActiveFocus();
        else if (key === Qt.Key_Backspace && root.query !== "")
            searchInput.text = searchInput.text.slice(0, -1);
        else if (alt && key === Qt.Key_C)
            root.sortBy = "cpu";
        else if (alt && key === Qt.Key_M)
            root.sortBy = "memory";
        else if (alt && key === Qt.Key_G)
            root.sortBy = "gpu";
        else if (alt && key === Qt.Key_1)
            root.filter = "apps";
        else if (alt && key === Qt.Key_2)
            root.filter = "mine";
        else if (alt && key === Qt.Key_3)
            root.filter = "system";
        else if (alt && key === Qt.Key_T)
            root.tree = !root.tree;
        else if (alt && key === Qt.Key_P)
            root.togglePause();

        else if (!alt && !ctrl && event.text.length === 1 && event.text >= " ") {
            // Type to search: the letter goes to the search box.
            searchInput.text += event.text;
            searchInput.forceActiveFocus();
            searchInput.cursorPosition = searchInput.text.length;
        } else {
            return ;
        }
        event.accepted = true;
    }

    function toggleSelected() {
        const row = root.selectedRow;
        if (row && row.kind === "group" && row.group.members.length > 1)
            root.setExpanded(row.group.program, !root.expanded[row.group.program]);

    }

    // Reads one line from sysmon.py.
    function ingest(line) {
        let data;
        try {
            data = JSON.parse(line);
        } catch (e) {
            return ;
        }
        const push = (list, value) => {
            const next = list.concat([value === null || value === undefined ? 0 : value]);
            return next.length > root.historyLength ? next.slice(next.length - root.historyLength) : next;
        };
        root.cpuHistory = push(root.cpuHistory, data.cpu ? data.cpu.usage : 0);
        root.gpuHistory = push(root.gpuHistory, data.gpu ? data.gpu.busy : 0);
        root.decodeHistory = push(root.decodeHistory, data.gpu ? data.gpu.decode : 0);
        root.netRxHistory = push(root.netRxHistory, data.network ? data.network.rx : 0);
        root.netTxHistory = push(root.netTxHistory, data.network ? data.network.tx : 0);
        root.diskReadHistory = push(root.diskReadHistory, data.diskIo ? data.diskIo.read : 0);
        root.diskWriteHistory = push(root.diskWriteHistory, data.diskIo ? data.diskIo.write : 0);
        // Per program CPU, for programs seen now.
        const sums = {};
        for (const p of data.processes || [])
            sums[p.program] = (sums[p.program] || 0) + p.cpu;

        const history = {};
        for (const program in sums)
            history[program] = push(root.appHistory[program] || [], Math.min(100, sums[program]));

        root.appHistory = history;
        root.sample = data;
        // Keep the same row selected.
        const index = root.rows.findIndex((r) => {
            return r.key === root.selectedKey;
        });
        root.selectedIndex = index >= 0 ? index : Math.min(root.selectedIndex, Math.max(0, root.rows.length - 1));
        if (root.rows[root.selectedIndex])
            root.selectedKey = root.rows[root.selectedIndex].key;

    }

    function select(index) {
        if (root.rows.length === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(index, root.rows.length - 1));
        root.selectedKey = root.rows[root.selectedIndex].key;
        processList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
    }

    function setExpanded(program, open) {
        const next = Object.assign({}, root.expanded);
        if (open)
            next[program] = true;
        else
            delete next[program];
        root.expanded = next;
    }

    // Right / Enter: expand a group. Left: collapse, go to the group, or back.
    function expandSelected() {
        const row = root.selectedRow;
        if (row && row.kind === "group" && row.group.members.length > 1)
            root.setExpanded(row.group.program, true);

    }

    function collapseSelected() {
        const row = root.selectedRow;
        if (!row) {
            root.goBack();
            return ;
        }
        if (row.kind === "process") {
            root.setExpanded(row.group.program, false);
            root.selectedKey = row.group.key;
            root.select(root.rows.findIndex((r) => {
                return r.key === row.group.key;
            }));
        } else if (root.expanded[row.group.program]) {
            root.setExpanded(row.group.program, false);
        } else {
            root.goBack();
        }
    }

    // Left: back to Control Menu › Trigger › System tools.
    function goBack() {
        root.close();
        root.backRequested();
        Quickshell.execDetached(["qs", "ipc", "call", "controlmenu", "openAt", root.backRoute]);
    }

    // Every process under the filter as a tree, children under the process
    // that started them. While searching: just the matches, flat.
    function treeRows() {
        const byProgram = {};
        for (const g of root.groups)
            byProgram[g.program] = g;

        const procs = [];
        for (const g of root.groups)
            for (const m of g.members) procs.push(m)

        const value = (x) => {
            return root.sortBy === "memory" ? x.memory : root.sortBy === "gpu" ? x.gpu : x.cpu;
        };
        const words = root.query.toLowerCase().split(/\s+/).filter((w) => {
            return w !== "";
        });
        const row = (p, depth) => {
            return {
                "kind": "process",
                "key": "p:" + p.pid,
                "group": byProgram[p.program],
                "process": p,
                "depth": depth
            };
        };
        if (words.length > 0) {
            return procs.filter((p) => {
                const haystack = (p.name + " " + p.command).toLowerCase();
                return words.every((w) => {
                    return haystack.includes(w);
                });
            }).sort((a, b) => {
                return value(b) - value(a);
            }).map((p) => {
                return row(p, 0);
            });
        }
        const present = {};
        const children = {};
        for (const p of procs)
            present[p.pid] = true;

        for (const p of procs) {
            const parent = present[p.ppid] ? p.ppid : 0;
            (children[parent] = children[parent] || []).push(p);
        }
        const out = [];
        const walk = (pid, depth) => {
            const list = (children[pid] || []).sort((a, b) => {
                return value(b) - value(a) || a.pid - b.pid;
            });
            for (const p of list) {
                out.push(row(p, depth));
                walk(p.pid, depth + 1);
            }
        };
        walk(0, 0);
        return out;
    }

    // The pids of the selected row: the whole program or one process.
    function selectedPids() {
        const row = root.selectedRow;
        if (!row)
            return [];

        return row.kind === "group" ? row.group.members.map((m) => {
            return String(m.pid);
        }) : [String(row.process.pid)];
    }

    function selectedTitle() {
        const row = root.selectedRow;
        return !row ? "" : row.kind === "group" ? root.appName(row.group.program) : row.process.name;
    }

    // Runs a command on the selected pids and notifies the result.
    function runOnSelected(command, message) {
        const pids = root.selectedPids();
        if (pids.length === 0)
            return ;

        Quickshell.execDetached(["sh", "-c", "title=$1; msg=$2; shift 2; if err=$(" + command + " \"$@\" 2>&1); then notify-send -a 'System monitor' \"$title\" \"$msg\"; else notify-send -u critical -a 'System monitor' \"$title\" \"$err\"; fi", "sh", root.selectedTitle(), message].concat(pids));
    }

    // Pauses the selection (SIGSTOP), or resumes it (SIGCONT) if paused.
    function togglePause() {
        const row = root.selectedRow;
        if (!row)
            return ;

        const paused = row.kind === "group" ? row.group.paused : row.process.state === "T";
        root.runOnSelected(paused ? "kill -CONT" : "kill -STOP", paused ? "Resumed" : "Paused");
    }

    // Changes priority: step +5 = lower priority (nicer), -5 = higher.
    // Higher than normal (below 0) needs root and shows an error.
    function changePriority(step) {
        const row = root.selectedRow;
        if (!row)
            return ;

        const current = row.kind === "group" ? row.group.main.nice : row.process.nice;
        const next = Math.max(-20, Math.min(19, current + step));
        root.runOnSelected("renice -n " + next + " -p", "Priority " + next + " (" + root.priorityName(next) + ")");
    }

    function priorityName(nice) {
        return nice < 0 ? "high" : nice === 0 ? "normal" : nice < 10 ? "low" : "lowest";
    }

    function stateName(state) {
        return ({
            "R": "Running",
            "S": "Sleeping",
            "D": "Waiting for disk",
            "T": "Paused",
            "t": "Stopped by debugger",
            "Z": "Zombie (finished)",
            "I": "Idle"
        })[state] || state || "–";
    }

    // Ends the selected program (every process in it) or the selected
    // process. signalName is "TERM" (ask) or "KILL" (force).
    function stop(signalName) {
        root.runOnSelected("kill -" + signalName, signalName === "KILL" ? "Forced to quit" : "Asked to quit");
    }

    // A readable name from the program's desktop entry ("brave" -> "Brave").
    function appName(program) {
        try {
            const entry = DesktopEntries.heuristicLookup(program);
            if (entry && entry.name)
                return entry.name;

        } catch (e) {
        }
        return program;
    }

    function appIcon(program) {
        try {
            const entry = DesktopEntries.heuristicLookup(program);
            if (entry && entry.icon)
                return Quickshell.iconPath(entry.icon, true);

        } catch (e) {
        }
        return "";
    }

    function bytes(value) {
        const v = value || 0;
        if (v >= 1073741824)
            return (v / 1073741824).toFixed(1) + " GB";

        if (v >= 1048576)
            return Math.round(v / 1048576) + " MB";

        return Math.round(v / 1024) + " KB";
    }

    function rate(value) {
        return root.bytes(value).replace(" KB", " KB/s").replace(" MB", " MB/s").replace(" GB", " GB/s");
    }

    function duration(seconds) {
        const s = Math.max(0, Math.round(seconds || 0));
        const d = Math.floor(s / 86400);
        const h = Math.floor(s % 86400 / 3600);
        const m = Math.floor(s % 3600 / 60);
        if (d > 0)
            return d + " d " + h + " h";

        if (h > 0)
            return h + " h " + m + " min";

        return m + " min";
    }

    function percent(value) {
        return value === null || value === undefined ? "–" : (value < 10 ? value.toFixed(1) : Math.round(value)) + "%";
    }

    function color(name) {
        return Style.Theme.named(name);
    }

    onFilterChanged: root.select(0)
    onTreeChanged: root.select(0)
    onSortByChanged: root.select(0)
    onQueryChanged: root.select(0)

    Process {
        id: backend

        command: ["python3", Qt.resolvedUrl("sysmon.py").toString().replace("file://", ""), "1"]
        running: popup.isOpen
        onRunningChanged: {
            // Start with empty graphs each time the window opens.
            if (running) {
                root.cpuHistory = [];
                root.gpuHistory = [];
                root.decodeHistory = [];
                root.netRxHistory = [];
                root.netTxHistory = [];
                root.diskReadHistory = [];
                root.diskWriteHistory = [];
                root.appHistory = {};
            }
        }

        stdout: SplitParser {
            onRead: (data) => {
                return root.ingest(data);
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "")
                    console.warn("SystemMonitor:", text.trim());

            }
        }

    }

    Common.CenteredPopup {
        id: popup

        contentWidth: Math.round(root.screenWidth * root.widthShare)
        contentHeight: Math.round(root.screenHeight * root.heightShare)

        ColumnLayout {
            anchors.fill: parent
            spacing: Style.Theme.spacingMd

            // Title, tabs and uptime.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    text: "\u{F0128}  System monitor"
                    font.pixelSize: Style.Theme.fontLarge
                    font.bold: true
                    wrapMode: Text.NoWrap
                }

                Item {
                    Layout.preferredWidth: Style.Theme.spacingLg
                }

                Repeater {
                    model: [["processes", "Processes"], ["performance", "Performance"]]

                    delegate: Rectangle {
                        id: tabButton

                        required property var modelData
                        readonly property bool active: root.tab === modelData[0]

                        implicitWidth: tabText.implicitWidth + Style.Theme.spacingLg * 2
                        implicitHeight: tabText.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusSm
                        color: tabButton.active ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.25) : tabMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                        Common.CustomText {
                            id: tabText

                            anchors.centerIn: parent
                            text: tabButton.modelData[1]
                            color: tabButton.active ? Style.Theme.accent : Style.Theme.textSecondary
                            font.bold: tabButton.active
                            wrapMode: Text.NoWrap
                        }

                        MouseArea {
                            id: tabMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                root.tab = tabButton.modelData[0];
                                root.focusTab();
                            }
                        }

                    }

                }

                Item {
                    Layout.fillWidth: true
                }

                Common.CustomText {
                    text: root.sample.uptime ? "up " + root.duration(root.sample.uptime) : "starting…"
                    variant: "caption"
                    color: Style.Theme.textSecondary
                    wrapMode: Text.NoWrap
                }

            }

            // ---------------- Processes ----------------
            // Has the keyboard while this tab is shown (see listKey()).
            ColumnLayout {
                id: processKeys

                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Style.Theme.spacingMd
                visible: root.tab === "processes"
                Keys.onPressed: (event) => {
                    return root.listKey(event);
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.Theme.spacingSm

                    Repeater {
                        model: [["apps", "Apps"], ["mine", "All mine"], ["system", "System"]]

                        delegate: Rectangle {
                            id: chip

                            required property var modelData
                            readonly property bool active: root.filter === modelData[0]

                            implicitWidth: chipText.implicitWidth + Style.Theme.spacingMd * 2
                            implicitHeight: chipText.implicitHeight + Style.Theme.spacingXs * 2
                            radius: Style.Theme.radiusSm
                            color: "transparent"
                            border.width: 1
                            border.color: chip.active ? Style.Theme.accent : Style.Theme.border

                            Common.CustomText {
                                id: chipText

                                anchors.centerIn: parent
                                text: chip.modelData[1] + "  " + (root.filterCounts[chip.modelData[0]] ?? 0)
                                variant: "caption"
                                color: chip.active ? Style.Theme.accent : Style.Theme.textSecondary
                                wrapMode: Text.NoWrap
                            }

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    root.filter = chip.modelData[0];
                                    processKeys.forceActiveFocus();
                                }
                            }

                        }

                    }

                    // Tree on/off (Alt+T).
                    Rectangle {
                        Layout.leftMargin: Style.Theme.spacingMd
                        implicitWidth: treeText.implicitWidth + Style.Theme.spacingMd * 2
                        implicitHeight: treeText.implicitHeight + Style.Theme.spacingXs * 2
                        radius: Style.Theme.radiusSm
                        color: root.tree ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.25) : "transparent"
                        border.width: 1
                        border.color: root.tree ? Style.Theme.accent : Style.Theme.border

                        Common.CustomText {
                            id: treeText

                            anchors.centerIn: parent
                            text: "\u{F0645}  Tree"
                            variant: "caption"
                            color: root.tree ? Style.Theme.accent : Style.Theme.textSecondary
                            wrapMode: Text.NoWrap
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                root.tree = !root.tree;
                                processKeys.forceActiveFocus();
                            }
                        }

                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Small search box; typing anywhere in the list lands here.
                    Rectangle {
                        Layout.preferredWidth: 260
                        implicitHeight: searchInput.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusSm
                        color: Style.Theme.surface
                        border.width: 1
                        border.color: searchInput.activeFocus ? Style.Theme.accent : root.query !== "" ? Style.Theme.border : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Style.Theme.spacingSm
                            anchors.rightMargin: Style.Theme.spacingSm
                            spacing: Style.Theme.spacingSm

                            Common.CustomText {
                                text: "\u{F0349}"
                                variant: "caption"
                                color: searchInput.activeFocus ? Style.Theme.accent : Style.Theme.textSecondary
                            }

                            TextInput {
                                id: searchInput

                                Layout.fillWidth: true
                                color: Style.Theme.textPrimary
                                selectionColor: Style.Theme.accent
                                font.family: Style.Theme.fontFamily
                                font.pixelSize: Style.Theme.fontSmall
                                clip: true
                                onTextChanged: root.query = text
                                Keys.onPressed: (event) => {
                                    if (event.key === Qt.Key_Escape) {
                                        searchInput.text = "";
                                        processKeys.forceActiveFocus();
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                        processKeys.forceActiveFocus();
                                    } else if (event.key === Qt.Key_Down) {
                                        root.select(root.selectedIndex + 1);
                                    } else if (event.key === Qt.Key_Up) {
                                        root.select(root.selectedIndex - 1);
                                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                                        root.switchTab();
                                    } else {
                                        return ;
                                    }
                                    event.accepted = true;
                                }

                                Common.CustomText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Type or / to search"
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    visible: searchInput.text === "" && !searchInput.activeFocus
                                }

                            }

                            Common.CustomText {
                                text: "×"
                                color: Style.Theme.textSecondary
                                visible: searchInput.text !== ""

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        searchInput.text = "";
                                        processKeys.forceActiveFocus();
                                    }
                                }

                            }

                        }

                        MouseArea {
                            anchors.fill: parent
                            z: -1
                            onClicked: searchInput.forceActiveFocus()
                        }

                    }

                    Common.CustomText {
                        text: (root.sample.processes || []).length + " processes"
                        variant: "caption"
                        color: Style.Theme.textSecondary
                        wrapMode: Text.NoWrap
                    }

                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Style.Theme.spacingLg

                    // The list.
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 3
                        spacing: Style.Theme.spacingXs

                        // Column headers; click to sort.
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: Style.Theme.spacingMd
                            Layout.rightMargin: Style.Theme.spacingMd
                            spacing: Style.Theme.spacingMd

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: "Name"
                                variant: "caption"
                                color: Style.Theme.textSecondary
                            }

                            Repeater {
                                model: [["cpu", "CPU", 64], ["memory", "Memory", 84], ["gpu", "GPU", 56]]

                                delegate: Common.CustomText {
                                    id: header

                                    required property var modelData

                                    Layout.preferredWidth: modelData[2]
                                    horizontalAlignment: Text.AlignRight
                                    text: modelData[1] + (root.sortBy === modelData[0] ? " ▾" : "")
                                    variant: "caption"
                                    font.bold: root.sortBy === modelData[0]
                                    color: root.sortBy === modelData[0] ? Style.Theme.accent : Style.Theme.textSecondary

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: root.sortBy = header.modelData[0]
                                    }

                                }

                            }

                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ListView {
                                id: processList

                                anchors.fill: parent
                                clip: true
                                spacing: 2
                                boundsBehavior: Flickable.StopAtBounds
                                model: popup.windowActive ? root.rows : []

                                delegate: Common.SelectableItem {
                                    id: row

                                    required property var modelData
                                    required property int index
                                    readonly property bool isGroup: modelData.kind === "group"
                                    readonly property var item: isGroup ? modelData.group : modelData.process

                                    width: processList.width
                                    implicitHeight: row.isGroup ? 38 : 30
                                    selected: index === root.selectedIndex
                                    onClicked: {
                                        root.select(row.index);
                                        processKeys.forceActiveFocus();
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: Style.Theme.spacingMd + (row.isGroup ? 0 : row.modelData.depth !== undefined ? row.modelData.depth * 14 : Style.Theme.spacingXl)
                                        anchors.rightMargin: Style.Theme.spacingMd
                                        spacing: Style.Theme.spacingMd

                                        // ▸ / ▾ for groups with more than one process.
                                        Common.CustomText {
                                            Layout.preferredWidth: 10
                                            text: row.isGroup && row.item.members.length > 1 ? (root.expanded[row.item.program] ? "▾" : "▸") : ""
                                            color: Style.Theme.textSecondary
                                            visible: row.isGroup
                                        }

                                        Item {
                                            Layout.preferredWidth: row.isGroup ? 22 : 0
                                            Layout.preferredHeight: 22
                                            visible: row.isGroup

                                            Image {
                                                id: appIconImage

                                                anchors.fill: parent
                                                source: row.isGroup ? root.appIcon(row.item.program) : ""
                                                sourceSize.width: 44
                                                sourceSize.height: 44
                                                asynchronous: true
                                                visible: status === Image.Ready
                                            }

                                            Common.CustomText {
                                                anchors.centerIn: parent
                                                text: "\u{F08C6}"
                                                color: Style.Theme.textSecondary
                                                visible: appIconImage.status !== Image.Ready
                                            }

                                        }

                                        Common.CustomText {
                                            Layout.fillWidth: true
                                            text: (row.isGroup ? root.appName(row.item.program) + (row.item.members.length > 1 ? "  (" + row.item.members.length + ")" : "") : (row.modelData.depth > 0 ? "└ " : "") + row.item.name + "  ·  " + row.item.pid) + ((row.isGroup ? row.item.paused : row.item.state === "T") ? "   ⏸ paused" : "")
                                            font.bold: row.isGroup
                                            variant: row.isGroup ? "body" : "caption"
                                            wrapMode: Text.NoWrap
                                            elide: Text.ElideRight
                                        }

                                        Common.CustomText {
                                            Layout.preferredWidth: 64
                                            horizontalAlignment: Text.AlignRight
                                            text: root.percent(row.item.cpu)
                                            variant: row.isGroup ? "body" : "caption"
                                            color: row.item.cpu >= 50 ? Style.Theme.warning : Style.Theme.textPrimary
                                            wrapMode: Text.NoWrap
                                        }

                                        Common.CustomText {
                                            Layout.preferredWidth: 84
                                            horizontalAlignment: Text.AlignRight
                                            text: root.bytes(row.item.memory)
                                            variant: row.isGroup ? "body" : "caption"
                                            wrapMode: Text.NoWrap
                                        }

                                        Common.CustomText {
                                            Layout.preferredWidth: 56
                                            horizontalAlignment: Text.AlignRight
                                            text: row.item.gpu > 0 ? root.percent(row.item.gpu) : "–"
                                            variant: row.isGroup ? "body" : "caption"
                                            color: row.item.gpu > 0 ? Style.Theme.textPrimary : Style.Theme.textSecondary
                                            wrapMode: Text.NoWrap
                                        }

                                    }

                                }

                            }

                            Common.CustomText {
                                anchors.centerIn: parent
                                text: !root.sample.processes ? "Reading processes…" : root.query !== "" ? "Nothing matches \"" + root.query + "\"" : "No programs here"
                                variant: "secondary"
                                visible: root.rows.length === 0
                            }

                        }

                    }

                    // Details of the selected program.
                    Rectangle {
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        Layout.preferredWidth: 2
                        Layout.maximumWidth: 420
                        radius: Style.Theme.radiusMd
                        color: Style.Theme.surface
                        visible: root.selectedGroup !== null

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Style.Theme.spacingLg
                            spacing: Style.Theme.spacingMd

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Style.Theme.spacingSm

                                Image {
                                    Layout.preferredWidth: 32
                                    Layout.preferredHeight: 32
                                    source: root.selectedGroup ? root.appIcon(root.selectedGroup.program) : ""
                                    sourceSize.width: 64
                                    sourceSize.height: 64
                                    visible: status === Image.Ready
                                }

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: root.selectedGroup ? root.appName(root.selectedGroup.program) : ""
                                    font.pixelSize: Style.Theme.fontLarge
                                    font.bold: true
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideRight
                                }

                                Common.CustomText {
                                    text: root.selectedGroup ? root.selectedGroup.members.length + (root.selectedGroup.members.length === 1 ? " process" : " processes") : ""
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.NoWrap
                                }

                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Style.Theme.spacingXl

                                Stat {
                                    value: root.selectedGroup ? root.percent(root.selectedGroup.cpu) : "–"
                                    label: "CPU"
                                    valueSize: Style.Theme.fontTitle
                                }

                                Stat {
                                    value: root.selectedGroup ? root.bytes(root.selectedGroup.memory) : "–"
                                    label: "memory"
                                    valueSize: Style.Theme.fontTitle
                                }

                                Stat {
                                    value: root.selectedGroup && root.selectedGroup.gpu > 0 ? root.percent(root.selectedGroup.gpu) : "–"
                                    label: "GPU"
                                    valueSize: Style.Theme.fontTitle
                                }

                            }

                            Common.CustomText {
                                text: "CPU, last " + root.historyLength + " s"
                                variant: "caption"
                                color: Style.Theme.textSecondary
                            }

                            Graph {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 72
                                length: root.historyLength
                                series: [{
                                    "values": root.selectedGroup ? root.appHistory[root.selectedGroup.program] || [] : [],
                                    "color": root.color(root.cpuColor)
                                }]
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: Style.Theme.spacingMd
                                rowSpacing: Style.Theme.spacingXs

                                Repeater {
                                    model: {
                                        const g = root.selectedGroup;
                                        const row = root.selectedRow;
                                        if (!g || !row)
                                            return [];

                                        // A process row shows that process; a program row the whole program.
                                        const one = row.kind === "process";
                                        const p = one ? row.process : g.main;
                                        const started = new Date(p.started * 1000);
                                        const lines = [[one ? "PID" : "Main PID", String(p.pid)], ["State", !one && g.paused ? "Paused" : root.stateName(p.state)], ["User", p.user || "–"], ["Threads", String(one ? p.threads : g.threads)], ["Priority", p.nice + "  (" + root.priorityName(p.nice) + ")"], ["Started", Qt.formatTime(started, "hh:mm") + "  (" + root.duration(root.sample.time - p.started) + ")"]];
                                        const ioRead = one ? p.ioRead : g.ioRead;
                                        const ioWrite = one ? p.ioWrite : g.ioWrite;
                                        lines.push(["Disk", p.mine ? "read " + root.rate(ioRead) + "  ·  write " + root.rate(ioWrite) : "– (not yours)"]);
                                        if (!one && g.members.length > 1) {
                                            const biggest = g.members.reduce((a, b) => {
                                                return b.memory > a.memory ? b : a;
                                            });
                                            lines.push(["Biggest", biggest.name + " · " + root.bytes(biggest.memory)]);
                                        }
                                        const vram = one ? p.vram : g.vram;
                                        const decode = one ? p.decode : g.decode;
                                        const encode = one ? p.encode : g.encode;
                                        if (vram > 0)
                                            lines.push(["VRAM", root.bytes(vram)]);

                                        if (decode > 0)
                                            lines.push(["Video decode", root.percent(decode)]);

                                        if (encode > 0)
                                            lines.push(["Video encode", root.percent(encode)]);

                                        lines.push(["Command", p.command || p.name]);
                                        return lines.reduce((all, line) => {
                                            return all.concat(line);
                                        }, []);
                                    }

                                    delegate: Common.CustomText {
                                        required property var modelData
                                        required property int index

                                        Layout.fillWidth: index % 2 === 1
                                        text: modelData
                                        variant: "caption"
                                        color: index % 2 === 0 ? Style.Theme.textSecondary : Style.Theme.textPrimary
                                        wrapMode: index % 2 === 1 ? Text.WrapAnywhere : Text.NoWrap
                                        maximumLineCount: 4
                                        elide: Text.ElideRight
                                    }

                                }

                            }

                            Item {
                                Layout.fillHeight: true
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: Style.Theme.spacingSm

                                Repeater {
                                    model: {
                                        const row = root.selectedRow;
                                        const one = row && row.kind === "process";
                                        const paused = row ? one ? row.process.state === "T" : row.group.paused : false;
                                        return [["TERM", one ? "End process" : "End app", Style.Theme.textPrimary], ["KILL", "Force kill", Style.Theme.error], ["PAUSE", paused ? "\u{F040A}  Resume" : "\u{F03E4}  Pause", Style.Theme.textPrimary], ["LOWER", "Priority −", Style.Theme.textPrimary], ["RAISE", "Priority +", Style.Theme.textPrimary]];
                                    }

                                    delegate: Rectangle {
                                        id: action

                                        required property var modelData

                                        implicitWidth: actionText.implicitWidth + Style.Theme.spacingLg * 2
                                        implicitHeight: actionText.implicitHeight + Style.Theme.spacingSm * 2
                                        radius: Style.Theme.radiusSm
                                        color: actionMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                                        border.width: 1
                                        border.color: Style.Theme.border

                                        Common.CustomText {
                                            id: actionText

                                            anchors.centerIn: parent
                                            text: action.modelData[1]
                                            color: action.modelData[2]
                                            variant: "caption"
                                            wrapMode: Text.NoWrap
                                        }

                                        MouseArea {
                                            id: actionMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: {
                                                const what = action.modelData[0];
                                                if (what === "PAUSE")
                                                    root.togglePause();
                                                else if (what === "LOWER")
                                                    root.changePriority(5);
                                                else if (what === "RAISE")
                                                    root.changePriority(-5);
                                                else
                                                    root.stop(what);
                                                processKeys.forceActiveFocus();
                                            }
                                        }

                                    }

                                }

                            }

                        }

                    }

                }

                Common.KeyHints {
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    leftText: "↑ ↓ Select  ·  → ← Group  ·  Type to search  ·  Alt+C/M/G Sort  ·  Alt+1/2/3 Filter  ·  Alt+T Tree  ·  Tab Performance"
                    rightText: "Del End  ·  Shift+Del Kill  ·  Alt+P Pause  ·  Alt+↑↓ Priority  ·  Esc Close"
                }

            }

            // ---------------- Performance ----------------
            FocusScope {
                id: performanceKeys

                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.tab === "performance"
                Keys.onPressed: (event) => {
                    if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                        root.switchTab();
                    else if (event.key === Qt.Key_Escape)
                        root.close();
                    else if (event.key === Qt.Key_Left)
                        root.goBack();
                    else
                        return ;
                    event.accepted = true;
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Style.Theme.spacingMd

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Style.Theme.spacingMd

                        // CPU card.
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Style.Theme.radiusMd
                            color: Style.Theme.surface

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Style.Theme.spacingLg
                                spacing: Style.Theme.spacingMd

                                RowLayout {
                                    Layout.fillWidth: true

                                    Common.CustomText {
                                        text: "\u{F0EE0}  CPU"
                                        font.bold: true
                                        color: root.color(root.cpuColor)
                                        wrapMode: Text.NoWrap
                                    }

                                    Common.CustomText {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignRight
                                        text: root.sample.cpu ? root.sample.cpu.model + "  ·  " + root.sample.cpu.cores + " threads" : ""
                                        variant: "caption"
                                        color: Style.Theme.textSecondary
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideLeft
                                    }

                                }

                                RowLayout {
                                    spacing: Style.Theme.spacingXl

                                    Stat {
                                        value: root.sample.cpu ? root.percent(root.sample.cpu.usage) : "–"
                                        label: "usage"
                                    }

                                    Stat {
                                        value: root.sample.cpu && root.sample.cpu.temp !== null ? root.sample.cpu.temp + " °C" : "–"
                                        label: "temperature"
                                    }

                                    Stat {
                                        value: root.sample.cpu && root.sample.cpu.ghz ? root.sample.cpu.ghz.toFixed(1) : "–"
                                        label: "GHz"
                                    }

                                }

                                Graph {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumHeight: 60
                                    length: root.historyLength
                                    series: [{
                                        "values": root.cpuHistory,
                                        "color": root.color(root.cpuColor)
                                    }]
                                }

                                Common.CustomText {
                                    text: "Per core"
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                }

                                // One tile per core, stronger color = busier.
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Repeater {
                                        model: root.sample.cpu ? root.sample.cpu.perCore : []

                                        delegate: Rectangle {
                                            required property var modelData

                                            width: 26
                                            height: 22
                                            radius: 3
                                            color: Style.Theme.tint(Style.Theme.surfaceHover, root.color(root.cpuColor), 0.15 + 0.85 * Math.min(1, modelData / 100))

                                            Common.CustomText {
                                                anchors.centerIn: parent
                                                text: Math.round(parent.modelData)
                                                font.pixelSize: 10
                                                color: parent.modelData > 55 ? Style.Theme.background : Style.Theme.textSecondary
                                            }

                                        }

                                    }

                                }

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: {
                                        const all = (root.sample.processes || []).slice();
                                        const sums = {};
                                        for (const p of all)
                                            sums[p.program] = (sums[p.program] || 0) + p.cpu;

                                        const best = Object.keys(sums).sort((a, b) => {
                                            return sums[b] - sums[a];
                                        }).slice(0, 3).map((name) => {
                                            return root.appName(name) + " " + root.percent(sums[name]);
                                        });
                                        return "Top  " + best.join("  ·  ") + (root.sample.cpu && root.sample.cpu.profile ? "      Profile  " + root.sample.cpu.profile : "");
                                    }
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.Wrap
                                }

                                // Load average (how many things wait for the CPU) and counts.
                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: {
                                        const c = root.sample.cpu;
                                        if (!c || !c.load)
                                            return "";

                                        return "Load  " + c.load.map((v) => {
                                            return v.toFixed(2);
                                        }).join("  ·  ") + "      Processes  " + c.processes + "      Threads  " + c.threads;
                                    }
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.Wrap
                                }

                            }

                        }

                        // GPU card.
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Style.Theme.radiusMd
                            color: Style.Theme.surface

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Style.Theme.spacingLg
                                spacing: Style.Theme.spacingMd
                                visible: !!root.sample.gpu

                                RowLayout {
                                    Layout.fillWidth: true

                                    Common.CustomText {
                                        text: "\u{F0379}  GPU"
                                        font.bold: true
                                        color: root.color(root.gpuColor)
                                        wrapMode: Text.NoWrap
                                    }

                                    Common.CustomText {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignRight
                                        text: root.sample.gpu ? root.sample.gpu.name : ""
                                        variant: "caption"
                                        color: Style.Theme.textSecondary
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideLeft
                                    }

                                }

                                RowLayout {
                                    spacing: Style.Theme.spacingXl

                                    Stat {
                                        value: root.sample.gpu ? root.percent(root.sample.gpu.busy) : "–"
                                        label: "usage"
                                    }

                                    Stat {
                                        value: root.sample.gpu && root.sample.gpu.temp !== null ? root.sample.gpu.temp + " °C" : "–"
                                        label: "temperature"
                                    }

                                    Stat {
                                        value: root.sample.gpu ? root.percent(root.sample.gpu.decode) : "–"
                                        label: "video decode"
                                    }

                                }

                                Graph {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumHeight: 60
                                    length: root.historyLength
                                    series: [{
                                        "values": root.gpuHistory,
                                        "color": root.color(root.gpuColor)
                                    }, {
                                        "values": root.decodeHistory,
                                        "color": root.color(root.decodeColor)
                                    }]
                                }

                                Common.CustomText {
                                    text: "<font color=\"" + root.color(root.gpuColor) + "\">━</font> usage    <font color=\"" + root.color(root.decodeColor) + "\">━</font> video decode"
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    textFormat: Text.StyledText
                                }

                                Meter {
                                    Layout.fillWidth: true
                                    label: "VRAM"
                                    color: root.color(root.gpuColor)
                                    fraction: root.sample.gpu && root.sample.gpu.vramTotal ? root.sample.gpu.vramUsed / root.sample.gpu.vramTotal : 0
                                    value: root.sample.gpu ? root.bytes(root.sample.gpu.vramUsed) + " / " + root.bytes(root.sample.gpu.vramTotal) : "–"
                                }

                                Meter {
                                    Layout.fillWidth: true
                                    label: "Shared (GTT)"
                                    color: Qt.darker(root.color(root.gpuColor), 1.4)
                                    fraction: root.sample.gpu && root.sample.gpu.gttTotal ? root.sample.gpu.gttUsed / root.sample.gpu.gttTotal : 0
                                    value: root.sample.gpu ? root.bytes(root.sample.gpu.gttUsed) + " / " + root.bytes(root.sample.gpu.gttTotal) : "–"
                                    visible: !!(root.sample.gpu && root.sample.gpu.gttTotal)
                                }

                                Meter {
                                    Layout.fillWidth: true
                                    label: "Clock"
                                    color: root.color(root.diskColor)
                                    fraction: root.sample.gpu && root.sample.gpu.maxClock ? (root.sample.gpu.clock || 0) / root.sample.gpu.maxClock : 0
                                    value: root.sample.gpu && root.sample.gpu.clock ? root.sample.gpu.clock + " / " + root.sample.gpu.maxClock + " MHz" : "–"
                                    visible: !!(root.sample.gpu && root.sample.gpu.maxClock)
                                }

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: {
                                        const sums = {};
                                        for (const p of root.sample.processes || [])
                                            if (p.gpu > 0)
                                                sums[p.program] = (sums[p.program] || 0) + p.gpu;

                                        const best = Object.keys(sums).sort((a, b) => {
                                            return sums[b] - sums[a];
                                        }).slice(0, 3).map((name) => {
                                            return root.appName(name) + " " + root.percent(sums[name]);
                                        });
                                        const encode = root.sample.gpu && root.sample.gpu.encode > 0 ? "      Encode  " + root.percent(root.sample.gpu.encode) : "";
                                        const power = (root.sample.gpu && root.sample.gpu.watts !== null ? "      Power  " + root.sample.gpu.watts + " W" : "") + encode;
                                        return "Top  " + (best.length ? best.join("  ·  ") : "nothing") + power;
                                    }
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.Wrap
                                }

                            }

                            Common.CustomText {
                                anchors.centerIn: parent
                                text: root.sample.cpu ? "No GPU found" : "Reading…"
                                variant: "secondary"
                                visible: !root.sample.gpu
                            }

                        }

                    }

                    // Memory, network, disk, battery and sensors.
                    RowLayout {
                        Layout.fillWidth: true
                        // As tall as the tallest card, so CPU and GPU get the rest.
                        Layout.preferredHeight: implicitHeight
                        Layout.maximumHeight: implicitHeight
                        spacing: Style.Theme.spacingLg

                        InfoCard {
                            readonly property var m: root.sample.memory || {}

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            label: "\u{F035B}  Memory"
                            value: root.bytes(m.used) + " / " + root.bytes(m.total)
                            fraction: m.total ? m.used / m.total : 0
                            accentColor: root.color(root.memoryColor)
                            sub: m.swapTotal ? "Swap " + root.bytes(m.swapUsed) + " / " + root.bytes(m.swapTotal) : "No swap"
                        }

                        InfoCard {
                            readonly property var n: root.sample.network || {}

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            label: "\u{F06F3}  Network"
                            value: "↓ " + root.rate(n.rx)
                            sub: "↑ " + root.rate(n.tx)
                            series: [{
                                "values": root.netRxHistory,
                                "color": root.color(root.memoryColor)
                            }, {
                                "values": root.netTxHistory,
                                "color": root.color(root.diskColor)
                            }]
                            lines: (n.interfaces || []).filter((i) => {
                                return i.up;
                            }).map((i) => {
                                return (i.kind === "wifi" ? "\u{F05A9}  " : "\u{F0200}  ") + i.name + "   ↓ " + root.rate(i.rx) + "  ↑ " + root.rate(i.tx);
                            })
                        }

                        InfoCard {
                            readonly property var d: root.sample.disk || {}
                            readonly property var io: root.sample.diskIo || {}

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            label: "\u{F02CA}  Disk /"
                            value: d.total ? Math.round(100 * d.used / d.total) + "% used" : "–"
                            fraction: d.total ? d.used / d.total : 0
                            accentColor: root.color(root.diskColor)
                            series: [{
                                "values": root.diskReadHistory,
                                "color": root.color(root.cpuColor)
                            }, {
                                "values": root.diskWriteHistory,
                                "color": root.color(root.diskColor)
                            }]
                            sub: "Read " + root.rate(io.read) + "  ·  Write " + root.rate(io.write)
                            lines: d.total ? [root.bytes(d.free) + " free of " + root.bytes(d.total)] : []
                        }

                        InfoCard {
                            readonly property var b: root.sample.battery

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            visible: !!b
                            label: "\u{F0079}  Battery"
                            value: !b ? "–" : b.status === "Discharging" ? b.watts + " W" : b.status === "Charging" ? "Charging  " + b.watts + " W" : "Plugged in"
                            fraction: b ? b.percent / 100 : 0
                            accentColor: root.color(root.powerColor)
                            sub: b ? b.percent + "%" + (b.hoursLeft ? "  ·  " + root.duration(b.hoursLeft * 3600) + " left" : "") : ""
                            lines: {
                                if (!b)
                                    return [];

                                const out = [];
                                if (b.health !== null && b.health !== undefined)
                                    out.push("Health  " + b.health + "% of new");

                                if (b.cycles)
                                    out.push("Cycles  " + b.cycles);

                                return out;
                            }
                        }

                        // Every temperature and fan, hottest first.
                        InfoCard {
                            readonly property var all: root.sample.sensors || []
                            readonly property var temps: all.filter((x) => {
                                return x.kind === "temp";
                            }).sort((a, b) => {
                                return b.value - a.value;
                            })
                            readonly property var fans: all.filter((x) => {
                                return x.kind === "fan";
                            })

                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            Layout.fillHeight: true
                            label: "\u{F050F}  Sensors"
                            value: temps.length ? temps[0].value + " °C" : "–"
                            sub: temps.length ? "hottest: " + temps[0].chip + (temps[0].label !== temps[0].chip ? " " + temps[0].label : "") : "No sensors found"
                            lines: temps.slice(1, 6).map((x) => {
                                return x.chip + (x.label !== x.chip ? " " + x.label : "") + "   " + x.value + " °C";
                            }).concat(fans.map((x) => {
                                return x.label + "   " + x.value + " rpm";
                            }))
                        }

                    }

                    Common.KeyHints {
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        leftText: "Tab Processes  ·  ← Back"
                        rightText: "Esc Close"
                    }

                }

            }

        }

    }

    IpcHandler {
        target: "sysmon"

        // Opens on the tab it had last time.
        function open(): void {
            root.open("");
        }

        function toggle(): void {
            root.toggle("");
        }

        function close(): void {
            root.close();
        }

        // Opens (or closes) straight on Processes, e.g. from Ctrl+Shift+Esc.
        function processes(): void {
            root.toggle("processes");
        }

        // Opens (or closes) straight on Performance, e.g. from the bar.
        function performance(): void {
            root.toggle("performance");
        }
    }

}
