/**
 * BarProject.qml
 * ------------------------------------------------------------
 * Purpose: the git project you are working in: the repo of the focused
 * window (kitty -> zsh -> nvim). Shared by the project, github, todos
 * and worktime plugins, so it is worked out once.
 *     BarProject.root    "/home/hbackman/Projects/iv1351"  ("" = not a repo)
 *     BarProject.name    "iv1351"
 *     BarProject.branch, changed, ahead, behind, gitDir, folder
 *     BarProject.focused true while the focused window is in the repo
 *     BarProject.git     ["git", "-C", root] or with --git-dir/--work-tree
 *
 * HOW TO MODIFY:
 * - How often it checks again while nothing changes: interval below.
 * - Repos with their history in their own folder (like your qsgit) come
 *   from your Git window's state/git.json ("separate").
 *
 * NOTE:
 * - It only runs while a plugin uses it: a plugin calls use() when it is
 *   created and release() when it goes (see project/Module.qml).
 * - It keeps the last repo when you focus something that isn't one (a
 *   browser), so the plugins don't flicker; keepLast: false clears it.
 * - The work is scripts/focused_project.sh.
 */
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
pragma Singleton

Singleton {
    id: project

    // How many plugins use it; it runs only while this is above 0.
    property int users: 0
    // Keep the last repo while the focused window isn't in one.
    property bool keepLast: true
    readonly property int interval: 15000
    property string root: ""
    property string name: ""
    property string branch: ""
    property int changed: 0
    property int ahead: 0
    property int behind: 0
    // Where the history is for a repo like qsgit, else "".
    property string gitDir: ""
    // The focused window's folder (inside root).
    property string folder: ""
    readonly property bool isRepo: project.root !== ""
    // The focused window is in the repo right now (false while keepLast
    // shows the last one). worktime only counts while this is true.
    property bool focused: false
    // git for this repo.
    readonly property var git: project.gitDir !== "" ? ["git", "--git-dir=" + project.gitDir, "--work-tree=" + project.root] : ["git", "-C", project.root]
    // Environment so other tools (gh, rg) find the repo too.
    readonly property var env: project.gitDir !== "" ? ["env", "GIT_DIR=" + project.gitDir, "GIT_WORK_TREE=" + project.root] : ["env"]
    readonly property string home: Quickshell.env("HOME")
    // Repos with their history in their own folder: [{workTree, gitDir}].
    property var separateRepos: [{
        "workTree": "~/.config/quickshell",
        "gitDir": "~/.shell-git"
    }, {
        "workTree": "~/.config/nvim",
        "gitDir": "~/.nvim-git"
    }]

    function use() {
        project.users++;
        project.refresh();
    }

    function release() {
        project.users = Math.max(0, project.users - 1);
    }

    // Checks the focused window again (if a plugin uses it).
    function refresh() {
        if (project.users > 0 && !reader.running)
            reader.running = true;

    }

    // Opens the repo in your Git window.
    function openInGitWindow() {
        if (project.isRepo)
            Quickshell.execDetached(["qs", "ipc", "call", "git", "openRepo", project.root]);

    }

    // A new focused window: check after it has settled.
    Connections {
        function onActiveToplevelChanged() {
            settle.restart();
        }

        target: Hyprland
    }

    Timer {
        id: settle

        interval: 300
        onTriggered: project.refresh()
    }

    Timer {
        interval: project.interval
        running: project.users > 0
        repeat: true
        onTriggered: project.refresh()
    }

    Process {
        id: reader

        command: ["bash", Qt.resolvedUrl("scripts/focused_project.sh").toString().replace("file://", "")].concat(project.separateRepos.map((r) => {
            return r.workTree + "|" + r.gitDir;
        }))

        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\t");
                if (f.length < 8 || f[0] === "") {
                    project.focused = false;
                    if (!project.keepLast)
                        project.root = "";

                    return ;
                }
                project.focused = true;
                project.root = f[0];
                project.name = f[1];
                project.branch = f[2];
                project.changed = parseInt(f[3]) || 0;
                project.ahead = parseInt(f[4]) || 0;
                project.behind = parseInt(f[5]) || 0;
                project.gitDir = f[6];
                project.folder = f[7];
            }
        }

    }

    // Your Git window's separate repos.
    FileView {
        id: gitJson

        path: project.home + "/.config/quickshell/state/git.json"
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(gitJson.text());
                if (Array.isArray(data.separate) && data.separate.length > 0)
                    project.separateRepos = data.separate.map((s) => {
                    return {
                        "workTree": s.workTree,
                        "gitDir": s.gitDir
                    };
                });

            } catch (error) {
                console.warn("BarProject: state/git.json is not valid JSON:", error);
            }
        }
    }

}
