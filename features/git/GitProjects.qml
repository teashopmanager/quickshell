/**
 * GitProjects.qml
 * ------------------------------------------------------------
 * The Projects window: every git repository in one place. Commit, push,
 * pull, stage, switch branches and create new GitHub repos without a
 * terminal.
 *
 * RESPONSIBILITY:
 * - Lists the repos from git.py (normal ones in ~/Projects, and repos whose
 *   history lives in its own folder, like quickshell and nvim).
 * - Layout: a narrow repo list on the left; on the right a header (repo,
 *   branch, Fetch / Pull / Push), the changed files next to a diff that is
 *   always shown, and a panel with Commits / Branches / Stashes at the
 *   bottom.
 * - Runs one action at a time through git.py and shows the result as a
 *   notification (staging is quiet).
 * - IPC "git": toggle, open, close.
 *
 * HOW TO MODIFY:
 * - MORE FOLDERS TO SEARCH: "roots" in state/git.json (see git.py).
 * - WINDOW SIZE: widthShare and heightShare (share of the screen).
 * - COLUMN SIZES: listWidth (repos), filesWidth (changed files),
 *   bottomShare (height of the Commits / Branches / Stashes panel).
 * - BUTTONS: headerActions and messageActions; each id is handled in
 *   doAction(). ADD A BUTTON: a row there + a line in doAction().
 * - KEYS: listKey() for the list, the Keys handlers of the files, the
 *   diff, the message field, the overlays and the new repo form.
 *
 * NOTE:
 * - Keys in the list: type to search, ↑ ↓ pick a repo, Tab to the commit
 *   message, → into the changed files, Alt+B branches, Alt+L pull,
 *   Alt+P push, Alt+S stash, Alt+Z stashes, Alt+D discard all, Alt+N new
 *   repo, Alt+O open folder, Alt+G GitHub, Alt+V Neovim,
 *   Alt+1 / 2 / 3 bottom panel, Esc clear search / close.
 * - In the files: ↑ ↓ pick (the diff follows), Space stage / unstage,
 *   A stage / unstage all, Enter or → into the diff, Del discard, ← back.
 *   With the mouse: click a file for its diff, click its dot to stage it,
 *   its Discard button (shown on hover) discards it.
 * - Commit takes only the staged files when some are staged (file by file),
 *   else everything. During a merge it always takes everything.
 * - In the diff: ↑ ↓ PgUp PgDn scroll, Del discard, Esc / ← back.
 * - Alt+E adds the changes to the last commit (amend), Alt+X undoes the
 *   last commit; both only while it isn't pushed.
 * - In the branch picker: Ctrl+N or the New branch button makes a new
 *   branch, Enter switch, Alt+M merge into the current
 *   branch, Alt+D delete (Alt+Shift+D even if not merged).
 * - Alt+C lists the commits: ↑ ones aren't on GitHub yet; Enter pushes up
 *   to the picked one (it and the ones before it), later ones stay local;
 *   → shows what the commit changed.
 * - Esc always goes one step back: diff › changes › list › close.
 * - Discarding asks first (Enter yes, Esc no); it can't be undone.
 * - In the message: Enter commits, Ctrl+Enter commits and pushes.
 * - New repos and Publish need gh (github-cli) logged in; Alt+V needs
 *   kitty and nvim.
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

    property real widthShare: 0.86
    property real heightShare: 0.84
    // Width of the repo list and of the changed files, in pixels.
    property int listWidth: 250
    property int filesWidth: 360
    // Height of the Commits / Branches / Stashes panel (share of the right side).
    property real bottomShare: 0.3
    // Which list the bottom panel shows: "commits", "branches" or "stashes".
    property string bottomTab: "commits"
    readonly property string script: Qt.resolvedUrl("git.py").toString().replace("file://", "")
    // Every repo from git.py list.
    property var projects: []
    // Changed files, branches and log of the selected repo.
    property var detail: ({})
    property string query: ""
    property int selectedIndex: 0
    property string selectedId: ""
    // true while git.py runs an action (commit, push, ...).
    property bool busy: false
    property string busyText: ""
    // true when the running action shouldn't notify on success (staging).
    property bool actionQuiet: false
    // "" normal, "branches" branch picker, "new" new repo, "publish".
    property string overlay: ""
    // New repo / publish form.
    property string formFolder: "~/Projects/"
    property string formName: ""
    property bool formNameEdited: false
    property bool formPrivate: true
    property bool formSeparate: false

    readonly property var monitor: Hyprland.focusedMonitor
    readonly property int screenWidth: root.monitor ? Math.round(root.monitor.width / (root.monitor.scale || 1)) : 1440
    readonly property int screenHeight: root.monitor ? Math.round(root.monitor.height / (root.monitor.scale || 1)) : 900
    readonly property var filtered: {
        const words = root.query.toLowerCase().split(/\s+/).filter((w) => {
            return w !== "";
        });
        return root.projects.filter((p) => {
            const hay = (p.name + " " + p.path + " " + p.branch + " " + p.github).toLowerCase();
            return words.every((w) => {
                return hay.includes(w);
            });
        });
    }
    readonly property var selected: root.filtered[root.selectedIndex] || null
    // Branch picker rows: local, remote, and "create" for a new name.
    readonly property var branchRows: {
        const b = root.detail.branches || {
            "local": [],
            "remote": []
        };
        const text = branchFilter.text.trim();
        if (root.branchNew)
            return /^[\w.\-/]+$/.test(text) ? [{
            "kind": "create",
            "name": text
        }] : [];

        const match = (name) => {
            return text === "" || name.toLowerCase().includes(text.toLowerCase());
        };
        const rows = b.local.filter(match).map((name) => {
            return {
                "kind": "local",
                "name": name
            };
        }).concat(b.remote.filter(match).map((name) => {
            return {
                "kind": "remote",
                "name": name
            };
        }));
        const exists = b.local.includes(text) || b.remote.some((r) => {
            return r.split("/").slice(1).join("/") === text;
        });
        if (text !== "" && !exists && /^[\w.\-/]+$/.test(text))
            rows.push({
            "kind": "create",
            "name": text
        });

        return rows;
    }
    property int branchIndex: 0
    // true while the branch picker makes a new branch instead of switching.
    property bool branchNew: false
    // The selected changed file, while the file list has the keyboard.
    property int fileIndex: 0
    property int stashIndex: 0
    property int commitIndex: 0
    readonly property var unpushed: root.detail.unpushed || []
    // Commits overlay rows: the unpushed ones first, then the pushed ones.
    readonly property var commitRows: {
        const local = {};
        for (const c of root.unpushed)
            local[c.hash] = true;

        return root.unpushed.map((c) => {
            return Object.assign({
                "pushed": false
            }, c);
        }).concat((root.detail.log || []).filter((c) => {
            return !local[c.hash];
        }).map((c) => {
            return Object.assign({
                "pushed": true
            }, c);
        }));
    }
    // A question waiting for Enter (yes) or Esc (no): text, label, args.
    property var pending: null
    readonly property var stashes: root.detail.stashes || []
    // The diff shown on the right: path (file path or commit hash), title,
    // lines, commit (true for a commit's diff, false for a changed file).
    property var diff: null
    readonly property var files: root.detail.files || []
    readonly property int stagedCount: root.files.filter((f) => {
        return f.staged;
    }).length
    // Rows of the bottom panel for the chosen tab.
    readonly property var bottomRows: {
        if (root.bottomTab === "branches") {
            const b = root.detail.branches || {
                "local": [],
                "remote": []
            };
            return b.local.map((name) => {
                return {
                    "kind": "local",
                    "name": name
                };
            }).concat(b.remote.map((name) => {
                return {
                    "kind": "remote",
                    "name": name
                };
            }));
        }
        if (root.bottomTab === "stashes")
            return root.stashes;

        return root.commitRows;
    }
    // Header buttons: [id, label, key, primary].
    readonly property var headerActions: {
        const p = root.selected;
        if (!p)
            return [];

        const list = [["refresh", "Fetch", "Alt+R", false]];
        if (p.remote) {
            list.push(["pull", p.behind > 0 ? "Pull ↓" + p.behind : "Pull", "Alt+L", p.behind > 0]);
            list.push(["push", p.ahead > 0 ? "Push ↑" + p.ahead : "Push", "Alt+P", p.ahead > 0 || !p.upstream]);
        } else {
            list.push(["publish", "Publish to GitHub", "Alt+U", true]);
        }
       list.push(["editor", "Neovim", "Alt+V", false], ["folder", "Folder", "Alt+O", false]);
        if (p.github)
            list.push(["github", "GitHub", "Alt+G", false]);

        return list;
    }
    // Buttons under the commit message: [id, label, key, primary].
    readonly property var messageActions: {
        const p = root.selected;
        if (!p)
            return [];

        const list = [["commitpush", "Commit and push", "Ctrl+Enter", true], ["commit", root.stagedCount > 0 ? "Commit " + root.stagedCount + " staged" : "Commit all", "Enter", false]];
        if (root.files.length > 0)
            list.push(["stash", "Stash", "Alt+S", false], ["discard", "Discard all", "Alt+D", false]);

        // Only while the last commit is local (changing a pushed one needs a force push).
        if (p.hasCommits && root.detail.headPushed === false)
            list.push(["amend", "Add to last commit", "Alt+E", false], ["undo", "Undo last commit", "Alt+X", false]);

        if (root.commitRows.length > 0)
            list.push(["commits", root.unpushed.length > 0 ? "Commits (" + root.unpushed.length + " not pushed)" : "Commits", "Alt+C", false]);

        if (root.stashes.length > 0)
            list.push(["stashes", "Stashes (" + root.stashes.length + ")", "Alt+Z", false]);

        list.push(["branches", "Branches", "Alt+B", false]);
        return list;
    }

    function open() {
        root.overlay = "";
        searchInput.text = "";
        popup.open();
        listKeys.forceActiveFocus();
        root.refresh(false);
        // Then again with fetch, so ↑ ↓ counts are fresh.
        fetchTimer.restart();
    }

    function close() {
        popup.close();
    }

    function toggle() {
        if (popup.isOpen)
            root.close();
        else
            root.open();
    }

    function refresh(fetch) {
        listProc.command = ["python3", root.script, "list"].concat(fetch ? ["--fetch"] : []);
        if (!listProc.running)
            listProc.running = true;

    }

    function loadDetail() {
        if (!root.selected) {
            root.detail = {};
            return ;
        }
        showProc.command = ["python3", root.script, "show", root.selected.id];
        if (!showProc.running)
            showProc.running = true;
        else
            detailTimer.restart();
    }

    function select(index) {
        if (root.filtered.length === 0)
            return ;

        root.selectedIndex = Math.max(0, Math.min(index, root.filtered.length - 1));
        const id = root.filtered[root.selectedIndex].id;
        if (id !== root.selectedId) {
            // Another repo: start at its first file, drop the old diff.
            root.fileIndex = 0;
            root.diff = null;
        }
        root.selectedId = id;
        projectList.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        detailTimer.restart();
    }

    // Runs one git.py action; args after the command name.
    // quiet: no notification on success (errors still show).
    function act(label, args, quiet) {
        if (root.busy)
            return ;

        root.busy = true;
        root.busyText = label;
        root.actionQuiet = quiet === true;
        actionProc.command = ["python3", root.script].concat(args);
        actionProc.running = true;
    }

    function commit(push) {
        if (!root.selected)
            return ;

        root.act(push ? "Committing and pushing…" : "Committing…", ["commit", root.selected.id, messageInput.text].concat(push ? ["--push"] : []));
    }

    function openFolder() {
        if (root.selected)
            Quickshell.execDetached(["xdg-open", root.selected.workTree]);

    }

    function openGithub() {
        if (root.selected && root.selected.github)
            Quickshell.execDetached(["xdg-open", "https://github.com/" + root.selected.github]);

    }

    // Neovim in kitty, in the selected repo (for conflicts and bigger edits).
    // Repos with their history in its own folder get GIT_DIR / GIT_WORK_TREE,
    // so git plugins in Neovim (gitsigns, fugitive) find the history.
    function openEditor() {
        const p = root.selected;
        if (!p)
            return ;

        const env = p.kind === "separate" ? ["env", "GIT_DIR=" + p.gitDir, "GIT_WORK_TREE=" + p.workTree] : [];
        Quickshell.execDetached(env.concat(["kitty", "--directory", p.workTree, "nvim", "."]));
        root.close();
    }
    // Every button (header and under the message) ends up here.
    function doAction(what) {
        if (!root.selected)
            return ;

        if (what === "commitpush")
            root.commit(true);
        else if (what === "commit")
            root.commit(false);
        else if (what === "push")
            root.act("Pushing…", ["push", root.selected.id]);
        else if (what === "pull")
            root.act("Pulling…", ["pull", root.selected.id]);
        else if (what === "refresh")
            root.refresh(true);
        else if (what === "publish")
            root.showForm("publish");
        else if (what === "stash")
            root.stash();
        else if (what === "amend")
            root.amend();
        else if (what === "undo")
            root.undoCommit();
        else if (what === "discard")
            root.discardAll();
        else if (what === "commits")
            root.showCommits();
        else if (what === "stashes")
            root.showStashes();
        else if (what === "branches")
            root.showBranches();
        else if (what === "folder")
            root.openFolder();
        else if (what === "github")
            root.openGithub();
        else if (what === "editor")
            root.openEditor();
    }

    // Stage the file, or unstage it when it is fully staged.
    function toggleStage(index) {
        const file = root.files[index];
        if (!file || !root.selected)
            return ;

        root.fileIndex = index;
        const unstage = file.staged && !file.unstaged;
        root.act(unstage ? "Unstaging…" : "Staging…", [unstage ? "unstage" : "stage", root.selected.id, file.path], true);
    }

    // Stage everything, or unstage everything when all is staged.
    function stageAll() {
        if (!root.selected || root.files.length === 0)
            return ;

        const all = root.files.every((f) => {
            return f.staged && !f.unstaged;
        });
        root.act(all ? "Unstaging…" : "Staging…", [all ? "unstage" : "stage", root.selected.id], true);
    }

    function showForm(kind) {
        root.overlay = kind;
        root.formNameEdited = false;
        root.formPrivate = true;
        if (kind === "publish" && root.selected) {
            root.formFolder = root.selected.path;
            root.formName = root.selected.name;
        } else {
            root.formFolder = "~/Projects/";
            root.formName = "";
            root.formSeparate = false;
        }
        folderInput.text = root.formFolder;
        nameInput.text = root.formName;
        (kind === "publish" ? nameInput : folderInput).forceActiveFocus();
    }

    function submitForm() {
        const name = nameInput.text.trim();
        if (root.overlay === "publish")
            root.act("Publishing…", ["publish", root.selected.id, name, root.formPrivate ? "private" : "public"]);
        else
            root.act("Creating repo…", ["create", folderInput.text.trim(), name, root.formPrivate ? "private" : "public", root.formSeparate ? "separate" : "normal"]);
        root.overlay = "";
        listKeys.forceActiveFocus();
    }

    // Asks before running an action that can't be undone.
    function confirm(text, label, args) {
        root.pending = {
            "text": text,
            "label": label,
            "args": args
        };
        confirmKeys.forceActiveFocus();
    }

    function answer(yes) {
        const p = root.pending;
        root.pending = null;
        // Back where the question came from: the files, or the list.
        if (p && p.args[0] === "discard" && p.args.length > 2 && root.files.length > 1)
            fileList.forceActiveFocus();
        else
            listKeys.forceActiveFocus();
        if (yes && p)
            root.act(p.label, p.args);

    }

    function stash() {
        if (!root.selected)
            return ;

        root.act("Stashing…", ["stash", root.selected.id, messageInput.text.trim()]);
        messageInput.text = "";
    }

    function discardAll() {
        if (root.selected && (root.detail.files || []).length > 0)
            root.confirm("Discard all " + root.detail.files.length + " changes in " + root.selected.name + "?\nNew files are deleted. This can't be undone.", "Discarding…", ["discard", root.selected.id]);

    }

    function discardFile() {
        const file = (root.detail.files || [])[root.fileIndex];
        if (file)
            root.confirm("Discard the changes in " + file.path + "?" + (file.status === "A" ? "\nIt's a new file, so it is deleted." : "") + "\nThis can't be undone.", "Discarding…", ["discard", root.selected.id, file.path]);

    }

    // Loads the diff of the selected changed file (the right side follows
    // the file list). Leaves a commit diff alone while you read it.
    function loadFileDiff() {
        if (root.diff && root.diff.commit && diffList.activeFocus)
            return ;

        const file = root.files[root.fileIndex];
        if (!file || !root.selected) {
            root.diff = null;
            return ;
        }
        if (!root.diff || root.diff.commit || root.diff.path !== file.path)
            root.diff = {
            "path": file.path,
            "title": file.path,
            "lines": ["Loading…"],
            "commit": false
        };

        diffProc.command = ["python3", root.script, "diff", root.selected.id, file.path];
        if (!diffProc.running)
            diffProc.running = true;
        else
            diffTimer.restart();
    }

    // Enter / → in the files: the diff gets the keyboard to scroll.
    function showDiff(index) {
        if (!root.files[index])
            return ;

        root.fileIndex = index;
        root.loadFileDiff();
        diffList.forceActiveFocus();
    }

    // What one commit changed, on the right (from the commits list).
    function showCommitDiff(commit) {
        if (!root.selected || !commit)
            return ;

        root.overlay = "";
        root.diff = {
            "path": commit.hash,
            "title": commit.hash + "  " + commit.subject,
            "lines": ["Loading…"],
            "commit": true
        };
        diffList.contentY = 0;
        diffList.forceActiveFocus();
        diffProc.command = ["python3", root.script, "commitdiff", root.selected.id, commit.hash];
        diffProc.running = true;
    }

    function closeDiff() {
        if (root.diff && root.diff.commit) {
            // Back to the commits list it came from.
            root.overlay = "commits";
            commitKeys.forceActiveFocus();
            root.loadFileDiff();
            return ;
        }
        if (root.files.length > 0)
            fileList.forceActiveFocus();
        else
            listKeys.forceActiveFocus();
    }

    // A click in the bottom panel opens the full list on that row.
    function openBottom(index) {
        if (root.bottomTab === "branches") {
            root.showBranches();
            root.branchIndex = index;
        } else if (root.bottomTab === "stashes") {
            root.showStashes();
            root.stashIndex = index;
        } else {
            root.showCommits();
            root.commitIndex = index;
        }
    }

    function bottomText(row) {
        if (root.bottomTab === "branches")
            return (row.kind === "remote" ? "\u{F0163}  " : "\u{E725}  ") + row.name + (root.selected && row.name === root.selected.branch ? "   (current)" : "");

        if (root.bottomTab === "stashes")
            return row.message + "  ·  " + row.ref + " on " + row.branch + "  ·  " + row.when;

        return (row.pushed ? "   " : "↑  ") + row.hash + "  " + row.subject + "  ·  " + row.when;
    }

    function bottomColor(row) {
        if (root.bottomTab === "branches")
            return root.selected && row.name === root.selected.branch ? Style.Theme.accent : Style.Theme.textPrimary;

        if (root.bottomTab === "stashes")
            return Style.Theme.textPrimary;

        return row.pushed ? Style.Theme.textSecondary : Style.Theme.warning;
    }

    // Short status in the repo list: ●3 changed, ↑ to push, ↓ to pull.
    function bottomRowsCount(tab) {
        const b = root.detail.branches || {
            "local": [],
            "remote": []
        };
        return tab === "branches" ? b.local.length + b.remote.length : 0;
    }

    function badgeText(p) {
        const parts = [];
        if (p.changed > 0)
            parts.push("●" + p.changed);

        if (p.ahead > 0)
            parts.push("↑" + p.ahead);

        if (p.behind > 0)
            parts.push("↓" + p.behind);

        if (parts.length > 0)
            return parts.join(" ");

        if (!p.hasCommits)
            return "new";

        return p.remote ? "✓" : "local";
    }

    function badgeColor(p) {
        if (p.changed > 0)
            return Style.Theme.warning;

        if (p.ahead > 0 || p.behind > 0)
            return Style.Theme.accent;

        return p.remote ? Style.Theme.success : Style.Theme.textSecondary;
    }

    function amend() {
        if (!root.selected || !root.selected.hasCommits)
            return ;

        root.act("Changing the last commit…", ["amend", root.selected.id, messageInput.text.trim()]);
        messageInput.text = "";
    }

    function undoCommit() {
        if (root.selected && root.selected.hasCommits)
            root.act("Undoing the last commit…", ["undo", root.selected.id]);

    }

    // Merge or delete the branch selected in the branch picker.
    function branchAction(what, force) {
        const row = root.branchRows[root.branchIndex];
        if (!row || row.kind === "create")
            return ;

        if (what === "merge") {
            root.overlay = "";
            root.confirm("Merge " + row.name + " into " + root.selected.branch + "?", "Merging…", ["merge", root.selected.id, row.name]);
        } else if (what === "delete" && row.kind === "local") {
            root.overlay = "";
            root.confirm((force ? "Delete " + row.name + " even if it isn't merged?\nIts unmerged commits are lost." : "Delete the branch " + row.name + "?"), "Deleting branch…", ["deletebranch", root.selected.id, row.name].concat(force ? ["--force"] : []));
        }
    }

    function showCommits() {
        if (!root.selected)
            return ;

        root.overlay = "commits";
        root.bottomTab = "commits";
        root.commitIndex = 0;
        commitKeys.forceActiveFocus();
    }

    // Pushes the commit and the ones before it; later ones stay local.
    function pushTo(commit) {
        if (!root.selected || !commit || commit.pushed)
            return ;

        root.overlay = "";
        listKeys.forceActiveFocus();
        root.act("Pushing…", ["pushto", root.selected.id, commit.hash]);
    }

    function showStashes() {
        if (!root.selected)
            return ;

        root.overlay = "stashes";
        root.bottomTab = "stashes";
        root.stashIndex = 0;
        stashKeys.forceActiveFocus();
    }

    function stashAction(what) {
        const st = root.stashes[root.stashIndex];
        if (!st)
            return ;

        if (what === "drop") {
            root.overlay = "";
            root.confirm("Delete " + st.ref + " (" + st.message + ")?\nThis can't be undone.", "Deleting stash…", ["stashdrop", root.selected.id, st.ref]);
            return ;
        }
        root.overlay = "";
        listKeys.forceActiveFocus();
        root.act(what === "pop" ? "Popping stash…" : "Applying stash…", ["stashapply", root.selected.id, st.ref].concat(what === "pop" ? ["--pop"] : []));
    }

    function showBranches() {
        if (!root.selected)
            return ;

        root.overlay = "branches";
        root.bottomTab = "branches";
        root.branchNew = false;
        branchFilter.text = "";
        root.branchIndex = 0;
        branchFilter.forceActiveFocus();
    }

    function pickBranch() {
        const row = root.branchRows[root.branchIndex];
        if (!row)
            return ;

        root.overlay = "";
        listKeys.forceActiveFocus();
        if (row.kind === "create")
            root.act("Creating branch…", ["newbranch", root.selected.id, row.name]);
        else
            root.act("Switching…", ["switch", root.selected.id, row.name]);
    }

    function notify(title, text, critical) {
        Quickshell.execDetached(["notify-send", "-a", "Projects"].concat(critical ? ["-u", "critical"] : []).concat([title, text]));
    }

    // Keys while the project list has the keyboard.
    function listKey(event) {
        const alt = event.modifiers & Qt.AltModifier;
        const ctrl = event.modifiers & Qt.ControlModifier;
        const key = event.key;
        if (key === Qt.Key_Down || (ctrl && key === Qt.Key_N))
            root.select(root.selectedIndex + 1);
        else if (key === Qt.Key_Up || (ctrl && key === Qt.Key_P))
            root.select(root.selectedIndex - 1);
        else if (key === Qt.Key_Tab || key === Qt.Key_Return || key === Qt.Key_Enter)
            messageInput.forceActiveFocus();
        else if (key === Qt.Key_Escape && root.query !== "")
            searchInput.text = "";
        else if (key === Qt.Key_Escape)
            root.close();
        else if (key === Qt.Key_Backspace && root.query !== "")
            searchInput.text = searchInput.text.slice(0, -1);
        else if (alt && key === Qt.Key_1)
            root.bottomTab = "commits";
        else if (alt && key === Qt.Key_2)
            root.bottomTab = "branches";
        else if (alt && key === Qt.Key_3)
            root.bottomTab = "stashes";
        else if (alt && key === Qt.Key_V)
            root.openEditor();
        else if (alt && key === Qt.Key_B)
            root.showBranches();
        else if (alt && key === Qt.Key_S)
            root.stash();
        else if (alt && key === Qt.Key_Z)
            root.showStashes();
        else if (alt && key === Qt.Key_C)
            root.showCommits();
        else if (alt && key === Qt.Key_D)
            root.discardAll();
        else if (alt && key === Qt.Key_E)
            root.amend();
        else if (alt && key === Qt.Key_X)
            root.undoCommit();
        else if (key === Qt.Key_Right && (root.detail.files || []).length > 0) {
            root.fileIndex = Math.min(root.fileIndex, root.detail.files.length - 1);
            fileList.forceActiveFocus();
        }
        else if (alt && key === Qt.Key_L && root.selected)
            root.act("Pulling…", ["pull", root.selected.id]);
        else if (alt && key === Qt.Key_P && root.selected)
            root.act("Pushing…", ["push", root.selected.id]);
        else if (alt && key === Qt.Key_N)
            root.showForm("new");
        else if (alt && key === Qt.Key_U && root.selected && !root.selected.remote)
            root.showForm("publish");
        else if (alt && key === Qt.Key_O)
            root.openFolder();
        else if (alt && key === Qt.Key_G)
            root.openGithub();
        else if (alt && key === Qt.Key_R)
            root.refresh(true);
        else if (!alt && !ctrl && event.text.length === 1 && event.text >= " ")
            searchInput.text += event.text;
        else
            return ;
        event.accepted = true;
    }

    function statusText(p) {
        if (!p.hasCommits)
            return "no commits";

        if (p.changed > 0)
            return p.changed + " changed";

        if (!p.remote)
            return "not on GitHub";

        return "clean";
    }

    function syncText(p) {
        if (!p.remote)
            return "local only";

        if (!p.upstream)
            return "not pushed yet";

        const parts = [];
        if (p.ahead > 0)
            parts.push("↑" + p.ahead + " to push");

        if (p.behind > 0)
            parts.push("↓" + p.behind + " to pull");

        return parts.length ? parts.join(" · ") : "up to date";
    }

    onQueryChanged: root.select(0)

    Timer {
        id: fetchTimer

        interval: 400
        onTriggered: root.refresh(true)
    }

    Timer {
        id: diffTimer

        interval: 80
        onTriggered: root.loadFileDiff()
    }

    Timer {
        id: detailTimer

        interval: 120
        onTriggered: root.loadDetail()
    }

    Process {
        id: listProc

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    return ;
                }
                if (!data.ok) {
                    root.notify("Projects", data.error, true);
                    return ;
                }
                root.projects = data.projects;
                const index = root.filtered.findIndex((p) => {
                    return p.id === root.selectedId;
                });
                root.select(index >= 0 ? index : 0);
            }
        }

    }

    Process {
        id: showProc

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (data.ok && root.selected && data.id === root.selected.id) {
                        root.detail = data;
                        root.fileIndex = Math.min(root.fileIndex, Math.max(0, data.files.length - 1));
                        diffTimer.restart();
                    }

                } catch (e) {
                }
            }
        }

    }

    Process {
        id: diffProc

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (root.diff && data.path === root.diff.path)
                        root.diff = {
                        "path": root.diff.path,
                        "title": root.diff.title,
                        "commit": root.diff.commit,
                        "lines": data.ok ? data.lines.concat(data.truncated ? ["… (only the first 3000 lines)"] : []) : [data.error]
                    };

                } catch (e) {
                }
            }
        }

    }

    Process {
        id: actionProc

        onExited: root.busy = false

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    data = {
                        "ok": false,
                        "error": text || "git.py gave no answer"
                    };
                }
                if (data.ok) {
                    if (!root.actionQuiet)
                        root.notify(root.selected ? root.selected.name : "Projects", data.message, false);

                    if (data.message.startsWith("Committed"))
                        messageInput.text = "";

                    if (data.alias) {
                        // A new repo with its own history folder: its alias, ready to paste.
                        Quickshell.execDetached(["wl-copy", data.alias]);
                        root.notify("Alias copied", "Paste it into ~/.zshrc:\n" + data.alias, false);
                    }
                } else {
                    root.notify(root.busyText.replace("…", " failed"), data.error, true);
                }
                root.refresh(false);
                root.loadDetail();
            }
        }

    }

    Common.CenteredPopup {
        id: popup

        contentWidth: Math.round(root.screenWidth * root.widthShare)
        contentHeight: Math.round(root.screenHeight * root.heightShare)

        // Has the keyboard unless the message field or an overlay has it.
        ColumnLayout {
            id: listKeys

            anchors.fill: parent
            spacing: Style.Theme.spacingMd
            Keys.onPressed: (event) => {
                return root.listKey(event);
            }

            // Title, search and New repo.
            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    text: "\u{F02A2}  Projects"
                    font.pixelSize: Style.Theme.fontLarge
                    font.bold: true
                    wrapMode: Text.NoWrap
                }

                Common.CustomText {
                    text: root.busy ? root.busyText : ""
                    variant: "caption"
                    color: Style.Theme.accent
                    wrapMode: Text.NoWrap
                }

                Item {
                    Layout.fillWidth: true
                }

                Rectangle {
                    Layout.preferredWidth: 220
                    implicitHeight: searchInput.implicitHeight + Style.Theme.spacingSm * 2
                    radius: Style.Theme.radiusSm
                    color: Style.Theme.surface

                    TextInput {
                        id: searchInput

                        anchors.fill: parent
                        anchors.margins: Style.Theme.spacingSm
                        color: Style.Theme.textPrimary
                        font.family: Style.Theme.fontFamily
                        font.pixelSize: Style.Theme.fontSmall
                        readOnly: true
                        onTextChanged: root.query = text

                        Common.CustomText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{F0349}  Type to search"
                            variant: "caption"
                            color: Style.Theme.textSecondary
                            visible: searchInput.text === ""
                        }

                    }

                }

                Rectangle {
                    implicitWidth: newText.implicitWidth + Style.Theme.spacingMd * 2
                    implicitHeight: newText.implicitHeight + Style.Theme.spacingSm * 2
                    radius: Style.Theme.radiusSm
                    color: newMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                    border.width: 1
                    border.color: Style.Theme.border

                    Common.CustomText {
                        id: newText

                        anchors.centerIn: parent
                        text: "\u{F0415}  New repo"
                        variant: "caption"
                        wrapMode: Text.NoWrap
                    }

                    MouseArea {
                        id: newMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.showForm("new")
                    }

                }

            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Style.Theme.spacingMd

                // The projects: a narrow column, name and a short status.
                Item {
                    Layout.preferredWidth: root.listWidth
                    Layout.maximumWidth: root.listWidth
                    Layout.fillHeight: true

                    ListView {
                        id: projectList

                        anchors.fill: parent
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        model: popup.windowActive ? root.filtered : []

                        delegate: Common.SelectableItem {
                            id: row

                            required property var modelData
                            required property int index

                            width: projectList.width
                            implicitHeight: rowColumn.implicitHeight + Style.Theme.spacingSm * 2
                            selected: index === root.selectedIndex
                            onClicked: {
                                root.select(row.index);
                                listKeys.forceActiveFocus();
                            }

                            ColumnLayout {
                                id: rowColumn

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: Style.Theme.spacingMd
                                anchors.rightMargin: Style.Theme.spacingMd
                                spacing: 0

                                RowLayout {
                                    Layout.fillWidth: true

                                    Common.CustomText {
                                        Layout.fillWidth: true
                                        text: (row.modelData.kind === "separate" ? "\u{F0493}  " : "\u{F024B}  ") + row.modelData.name
                                        font.bold: true
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideRight
                                    }

                                    Common.CustomText {
                                        text: root.badgeText(row.modelData)
                                        variant: "caption"
                                        color: root.badgeColor(row.modelData)
                                        wrapMode: Text.NoWrap
                                    }

                                }

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: "\u{E725} " + row.modelData.branch
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideRight
                                }

                            }

                        }

                    }

                    Common.CustomText {
                        anchors.centerIn: parent
                        width: parent.width * 0.9
                        horizontalAlignment: Text.AlignHCenter
                        text: listProc.running && root.projects.length === 0 ? "Looking for repos…" : root.query !== "" ? "Nothing matches" : "No repos found in ~/Projects.\nAlt+N makes a new one."
                        variant: "secondary"
                        visible: root.filtered.length === 0
                    }

                }

                // The selected project.
                Rectangle {
                    id: details

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Style.Theme.radiusMd
                    color: Style.Theme.surface
                    visible: root.selected !== null

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Style.Theme.spacingMd
                        spacing: Style.Theme.spacingSm

                        // Header: name, remote, branch, sync state and the main actions.
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Style.Theme.spacingSm

                            Common.CustomText {
                                text: root.selected ? root.selected.name : ""
                                font.pixelSize: Style.Theme.fontLarge
                                font.bold: true
                                wrapMode: Text.NoWrap
                            }

                            // Branch chip: click or Alt+B.
                            Rectangle {
                                implicitWidth: branchText.implicitWidth + Style.Theme.spacingMd * 2
                                implicitHeight: branchText.implicitHeight + Style.Theme.spacingXs * 2
                                radius: Style.Theme.radiusSm
                                color: branchMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                                border.width: 1
                                border.color: Style.Theme.border

                                Common.CustomText {
                                    id: branchText

                                    anchors.centerIn: parent
                                    text: "\u{E725}  " + (root.selected ? root.selected.branch : "") + "  ▾"
                                    variant: "caption"
                                    wrapMode: Text.NoWrap
                                }

                                MouseArea {
                                    id: branchMouse

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.showBranches()
                                }

                            }

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: root.selected ? root.syncText(root.selected) + "  ·  " + (root.selected.github || root.selected.remote || root.selected.path) : ""
                                variant: "caption"
                                color: root.selected && (root.selected.ahead > 0 || root.selected.behind > 0) ? Style.Theme.accent : Style.Theme.textSecondary
                                wrapMode: Text.NoWrap
                                elide: Text.ElideMiddle
                            }

                            Repeater {
                                model: root.headerActions

                                delegate: GitButton {
                                    required property var modelData

                                    label: modelData[1]
                                    keyText: modelData[2]
                                    primary: modelData[3]
                                    dim: root.busy
                                    onClicked: root.doAction(modelData[0])
                                }

                            }

                        }

                        // A merge with conflicts is going on.
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: mergeRow.implicitHeight + Style.Theme.spacingSm * 2
                            radius: Style.Theme.radiusSm
                            color: Style.Theme.tint(Style.Theme.surface, Style.Theme.warning, 0.2)
                            visible: root.detail.merging === true

                            RowLayout {
                                id: mergeRow

                                anchors.fill: parent
                                anchors.margins: Style.Theme.spacingSm
                                spacing: Style.Theme.spacingSm

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: "Merge in progress" + (root.detail.conflicts > 0 ? ": " + root.detail.conflicts + " file(s) with conflicts (U). Fix them in Neovim, then commit." : ": everything is fixed, commit to finish.")
                                    variant: "caption"
                                    color: Style.Theme.warning
                                }

                                GitButton {
                                    label: "Abort merge"
                                    border.color: Style.Theme.warning
                                    onClicked: root.confirm("Abort the merge?\nEverything goes back to before the merge.", "Aborting merge…", ["abortmerge", root.selected.id])
                                }

                            }

                        }

                        // Changed files (left) and the diff (right).
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Style.Theme.spacingMd

                            ColumnLayout {
                                Layout.preferredWidth: root.filesWidth
                                Layout.maximumWidth: root.filesWidth
                                Layout.fillHeight: true
                                spacing: Style.Theme.spacingSm

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: "Changes  ·  " + root.files.length + (root.stagedCount > 0 ? "  ·  " + root.stagedCount + " staged" : "") + (fileList.activeFocus ? "" : "     → or click")
                                    variant: "caption"
                                    color: fileList.activeFocus ? Style.Theme.accent : Style.Theme.textSecondary
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideRight
                                }

                                ListView {
                                    id: fileList

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumHeight: 60
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    model: popup.windowActive ? root.files : []
                                    Keys.onPressed: (event) => {
                                        const count = root.files.length;
                                        if (event.key === Qt.Key_Down)
                                            root.fileIndex = Math.min(root.fileIndex + 1, count - 1);
                                        else if (event.key === Qt.Key_Up)
                                            root.fileIndex = Math.max(root.fileIndex - 1, 0);
                                        else if (event.key === Qt.Key_Space)
                                            root.toggleStage(root.fileIndex);
                                        else if (event.key === Qt.Key_A)
                                            root.stageAll();
                                        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_D)
                                            root.discardFile();
                                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Right)
                                            root.showDiff(root.fileIndex);
                                        else if (event.key === Qt.Key_Left || event.key === Qt.Key_Escape)
                                            listKeys.forceActiveFocus();
                                        else if (event.key === Qt.Key_Tab)
                                            messageInput.forceActiveFocus();
                                        else
                                            return ;
                                        fileList.positionViewAtIndex(root.fileIndex, ListView.Contain);
                                        event.accepted = true;
                                    }

                                    // Shows that the changes have the keyboard (Esc goes back).
                                    Rectangle {
                                        anchors.fill: parent
                                        anchors.margins: -3
                                        z: -1
                                        radius: Style.Theme.radiusSm
                                        color: "transparent"
                                        border.width: fileList.activeFocus ? 1 : 0
                                        border.color: Style.Theme.accent
                                    }

                                    // A click on the empty part of the list also goes in.
                                    MouseArea {
                                        anchors.fill: parent
                                        z: -1
                                        enabled: root.files.length > 0
                                        onClicked: fileList.forceActiveFocus()
                                    }

                                    delegate: Rectangle {
                                        id: fileRow

                                        required property var modelData
                                        required property int index
                                        // The file whose diff is shown.
                                        readonly property bool current: index === root.fileIndex

                                        width: fileList.width
                                        implicitHeight: fileLine.implicitHeight + 6
                                        radius: Style.Theme.radiusSm
                                        color: fileRow.current && fileList.activeFocus ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.2) : fileRow.current || fileMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                                        MouseArea {
                                            id: fileMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: {
                                                root.fileIndex = fileRow.index;
                                                fileList.forceActiveFocus();
                                            }
                                        }

                                        RowLayout {
                                            id: fileLine

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 4
                                            anchors.rightMargin: 4
                                            spacing: Style.Theme.spacingSm

                                            // Staged: ● all, ◐ partly, ○ not. Click toggles (Space).
                                            Common.CustomText {
                                                Layout.preferredWidth: 14
                                                text: fileRow.modelData.staged && fileRow.modelData.unstaged ? "◐" : fileRow.modelData.staged ? "●" : "○"
                                                color: fileRow.modelData.staged ? Style.Theme.success : Style.Theme.textSecondary
                                                variant: "caption"

                                                MouseArea {
                                                    anchors.fill: parent
                                                    anchors.margins: -4
                                                    onClicked: root.toggleStage(fileRow.index)
                                                }

                                            }

                                            Common.CustomText {
                                                Layout.preferredWidth: 14
                                                text: fileRow.modelData.status
                                                font.bold: true
                                                color: fileRow.modelData.status === "A" ? Style.Theme.success : fileRow.modelData.status === "D" || fileRow.modelData.status === "U" ? Style.Theme.error : Style.Theme.warning
                                                variant: "caption"
                                            }

                                            Common.CustomText {
                                                Layout.fillWidth: true
                                                text: fileRow.modelData.path
                                                variant: "caption"
                                                wrapMode: Text.NoWrap
                                                elide: Text.ElideMiddle
                                            }

                                            Common.CustomText {
                                                text: (fileRow.modelData.added !== "" ? "+" + fileRow.modelData.added : "") + (fileRow.modelData.removed !== "" && fileRow.modelData.removed !== "0" ? "  −" + fileRow.modelData.removed : "")
                                                variant: "caption"
                                                color: Style.Theme.textSecondary
                                                wrapMode: Text.NoWrap
                                                visible: !discardButton.visible
                                            }

                                            // Discard this file (asks first); shown on hover.
                                            Rectangle {
                                                id: discardButton

                                                implicitWidth: discardText.implicitWidth + Style.Theme.spacingSm * 2
                                                implicitHeight: discardText.implicitHeight + 2
                                                radius: Style.Theme.radiusSm
                                                color: discardMouse.containsMouse ? Style.Theme.tint(Style.Theme.surface, Style.Theme.error, 0.25) : "transparent"
                                                border.width: 1
                                                border.color: discardMouse.containsMouse ? Style.Theme.error : Style.Theme.border
                                                visible: fileMouse.containsMouse || discardMouse.containsMouse

                                                Common.CustomText {
                                                    id: discardText

                                                    anchors.centerIn: parent
                                                    text: "\u{F0450} Discard"
                                                    variant: "caption"
                                                    color: Style.Theme.error
                                                    wrapMode: Text.NoWrap
                                                }

                                                MouseArea {
                                                    id: discardMouse

                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    onClicked: {
                                                        root.fileIndex = fileRow.index;
                                                        root.discardFile();
                                                    }
                                                }

                                            }

                                        }

                                    }

                                    Common.CustomText {
                                        anchors.centerIn: parent
                                        text: "Nothing to commit"
                                        variant: "caption"
                                        color: Style.Theme.textSecondary
                                        visible: fileList.count === 0
                                    }

                                }

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: fileList.activeFocus ? "Space stage · A all · Enter diff · Del discard · Esc back" : root.stagedCount > 0 ? "Commit message  ·  commits the " + root.stagedCount + " staged file(s)" : "Commit message  ·  commits everything"
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: messageInput.implicitHeight + Style.Theme.spacingSm * 2
                                    radius: Style.Theme.radiusSm
                                    color: Style.Theme.background
                                    border.width: 1
                                    border.color: messageInput.activeFocus ? Style.Theme.accent : Style.Theme.border

                                    TextInput {
                                        id: messageInput

                                        anchors.fill: parent
                                        anchors.margins: Style.Theme.spacingSm
                                        color: Style.Theme.textPrimary
                                        selectionColor: Style.Theme.accent
                                        font.family: Style.Theme.fontFamily
                                        font.pixelSize: Style.Theme.fontMedium
                                        clip: true
                                        Keys.onPressed: (event) => {
                                            const ctrl = event.modifiers & Qt.ControlModifier;
                                            if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_E)
                                                root.amend();
                                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                                root.commit(ctrl);
                                            else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab)
                                                listKeys.forceActiveFocus();
                                            else
                                                return ;
                                            event.accepted = true;
                                        }

                                        Common.CustomText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width
                                            text: messageInput.activeFocus ? "What did you change?  (Enter commit · Ctrl+Enter and push · Alt+E add to last)" : "Tab to write a message"
                                            variant: "caption"
                                            color: Style.Theme.textSecondary
                                            elide: Text.ElideRight
                                            wrapMode: Text.NoWrap
                                            visible: messageInput.text === ""
                                        }

                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        z: -1
                                        onClicked: messageInput.forceActiveFocus()
                                    }

                                }

                                // Actions for the changes and commits (push / pull are in the header).
                                Flow {
                                    Layout.fillWidth: true
                                    spacing: Style.Theme.spacingSm

                                    Repeater {
                                        model: root.messageActions

                                        delegate: GitButton {
                                            required property var modelData

                                            label: modelData[1]
                                            keyText: modelData[2]
                                            primary: modelData[3]
                                            dim: root.busy
                                            onClicked: root.doAction(modelData[0])
                                        }

                                    }

                                }

                            }

                            // The diff: the selected file, or a commit (from the commits list).
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Style.Theme.radiusSm
                                color: Style.Theme.background
                                border.width: diffList.activeFocus ? 1 : 0
                                border.color: Style.Theme.accent

                                // A click gives the diff the keyboard (to scroll).
                                MouseArea {
                                    anchors.fill: parent
                                    enabled: root.diff !== null
                                    onClicked: diffList.forceActiveFocus()
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Style.Theme.spacingSm
                                    spacing: Style.Theme.spacingXs

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Style.Theme.spacingSm
                                        visible: root.diff !== null

                                        Common.CustomText {
                                            Layout.fillWidth: true
                                            text: root.diff ? (root.diff.commit ? "\u{F0718}  " : "") + root.diff.title : ""
                                            font.bold: true
                                            variant: "caption"
                                            wrapMode: Text.NoWrap
                                            elide: Text.ElideMiddle
                                        }

                                        GitButton {
                                            label: "\u{F0450}  Discard"
                                            labelColor: Style.Theme.error
                                            visible: root.diff !== null && !root.diff.commit
                                            onClicked: root.discardFile()
                                        }

                                        GitButton {
                                            label: "Back"
                                            visible: diffList.activeFocus
                                            onClicked: root.closeDiff()
                                        }

                                    }

                                    ListView {
                                        id: diffList

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds
                                        model: popup.windowActive && root.diff ? root.diff.lines : []
                                        Keys.onPressed: (event) => {
                                            const page = Math.max(1, Math.floor(diffList.height / 18));
                                            if (event.key === Qt.Key_Down)
                                                diffList.contentY = Math.min(diffList.contentY + 18, Math.max(0, diffList.contentHeight - diffList.height));
                                            else if (event.key === Qt.Key_Up)
                                                diffList.contentY = Math.max(diffList.contentY - 18, 0);
                                            else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_Space)
                                                diffList.contentY = Math.min(diffList.contentY + page * 18, Math.max(0, diffList.contentHeight - diffList.height));
                                            else if (event.key === Qt.Key_PageUp)
                                                diffList.contentY = Math.max(diffList.contentY - page * 18, 0);
                                            else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_D) && root.diff && !root.diff.commit)
                                                root.discardFile();
                                            else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Left)
                                                root.closeDiff();
                                            else
                                                return ;
                                            event.accepted = true;
                                        }

                                        delegate: Rectangle {
                                            id: diffLine

                                            required property var modelData
                                            readonly property string kind: modelData.startsWith("▸ ") ? "file" : modelData.startsWith("@@") ? "hunk" : modelData.startsWith("+") ? "add" : modelData.startsWith("-") ? "del" : ""

                                            width: diffList.width
                                            implicitHeight: diffText.implicitHeight + 2
                                            color: diffLine.kind === "add" ? Style.Theme.tint(Style.Theme.background, Style.Theme.success, 0.15) : diffLine.kind === "del" ? Style.Theme.tint(Style.Theme.background, Style.Theme.error, 0.15) : diffLine.kind === "file" ? Style.Theme.surface : "transparent"

                                            Common.CustomText {
                                                id: diffText

                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.leftMargin: Style.Theme.spacingXs
                                                text: diffLine.modelData === "" ? " " : diffLine.modelData
                                                variant: "caption"
                                                textFormat: Text.PlainText
                                                wrapMode: Text.WrapAnywhere
                                                font.bold: diffLine.kind === "file"
                                                color: diffLine.kind === "add" ? Style.Theme.success : diffLine.kind === "del" ? Style.Theme.error : diffLine.kind === "hunk" || diffLine.kind === "file" ? Style.Theme.accent : Style.Theme.textPrimary
                                            }

                                        }

                                    }

                                    Common.CustomText {
                                        Layout.fillWidth: true
                                        text: diffList.activeFocus ? "↑ ↓ PgUp PgDn scroll" + (root.diff && !root.diff.commit ? " · Del discard" : "") + " · Esc back" : root.diff ? "Enter or click to scroll" : ""
                                        variant: "caption"
                                        color: Style.Theme.textSecondary
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideRight
                                        visible: root.diff !== null
                                    }

                                }

                                Common.CustomText {
                                    anchors.centerIn: parent
                                    width: parent.width * 0.8
                                    horizontalAlignment: Text.AlignHCenter
                                    text: "Nothing changed.\nAlt+C, then → on a commit shows what it changed."
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    visible: root.diff === null
                                }

                            }

                        }

                        // Bottom panel: Commits · Branches · Stashes (Alt+1 / 2 / 3).
                        ColumnLayout {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.round(details.height * root.bottomShare)
                            Layout.maximumHeight: Math.round(details.height * root.bottomShare)
                            spacing: Style.Theme.spacingXs

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: Style.Theme.border
                            }

                            Row {
                                spacing: Style.Theme.spacingXs

                                Repeater {
                                    model: [["commits", "Commits" + (root.unpushed.length > 0 ? "  ↑" + root.unpushed.length : ""), "Alt+1"], ["branches", "Branches  " + root.bottomRowsCount("branches"), "Alt+2"], ["stashes", "Stashes  " + root.stashes.length, "Alt+3"]]

                                    delegate: Rectangle {
                                        id: tab

                                        required property var modelData
                                        readonly property bool active: root.bottomTab === modelData[0]

                                        implicitWidth: tabRow.implicitWidth + Style.Theme.spacingMd * 2
                                        implicitHeight: tabRow.implicitHeight + Style.Theme.spacingXs * 2
                                        radius: Style.Theme.radiusSm
                                        color: tab.active ? Style.Theme.surfaceHover : tabMouse.containsMouse ? Style.Theme.tint(Style.Theme.surface, Style.Theme.surfaceHover, 0.5) : "transparent"

                                        Row {
                                            id: tabRow

                                            anchors.centerIn: parent
                                            spacing: Style.Theme.spacingSm

                                            Common.CustomText {
                                                text: tab.modelData[1]
                                                variant: "caption"
                                                font.bold: tab.active
                                                color: tab.active ? Style.Theme.textPrimary : Style.Theme.textSecondary
                                            }

                                            Common.CustomText {
                                                text: tab.modelData[2]
                                                variant: "caption"
                                                color: Style.Theme.textSecondary
                                            }

                                        }

                                        MouseArea {
                                            id: tabMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: root.bottomTab = tab.modelData[0]
                                        }

                                    }

                                }

                            }

                            ListView {
                                id: bottomList

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 1
                                boundsBehavior: Flickable.StopAtBounds
                                model: popup.windowActive ? root.bottomRows : []

                                delegate: Rectangle {
                                    id: bottomRow

                                    required property var modelData
                                    required property int index
                                    readonly property bool canPushHere: root.bottomTab === "commits" && bottomRow.modelData.pushed === false

                                    width: bottomList.width
                                    implicitHeight: Math.max(bottomText.implicitHeight, bottomPushText.implicitHeight + 2) + 6
                                    radius: Style.Theme.radiusSm
                                    color: bottomMouse.containsMouse || bottomPushMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                                    MouseArea {
                                        id: bottomMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: root.openBottom(bottomRow.index)
                                    }

                                    Common.CustomText {
                                        id: bottomText

                                        anchors.left: parent.left
                                        anchors.right: bottomPush.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: Style.Theme.spacingSm
                                        text: root.bottomText(bottomRow.modelData)
                                        color: root.bottomColor(bottomRow.modelData)
                                        variant: "caption"
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideRight
                                    }

                                    // Push this commit and the ones before it.
                                    Rectangle {
                                        id: bottomPush

                                        anchors.right: parent.right
                                        anchors.rightMargin: Style.Theme.spacingSm
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitWidth: bottomPushText.implicitWidth + Style.Theme.spacingSm * 2
                                        implicitHeight: bottomPushText.implicitHeight + 2
                                        radius: Style.Theme.radiusSm
                                        color: bottomPushMouse.containsMouse ? Style.Theme.surface : "transparent"
                                        border.width: 1
                                        border.color: Style.Theme.border
                                        opacity: bottomRow.canPushHere && (bottomMouse.containsMouse || bottomPushMouse.containsMouse) ? 1 : 0

                                        Common.CustomText {
                                            id: bottomPushText

                                            anchors.centerIn: parent
                                            text: "Push up to here"
                                            variant: "caption"
                                            wrapMode: Text.NoWrap
                                        }

                                        MouseArea {
                                            id: bottomPushMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: bottomRow.canPushHere
                                            onClicked: root.pushTo(bottomRow.modelData)
                                        }

                                    }

                                }

                                Common.CustomText {
                                    anchors.centerIn: parent
                                    text: root.bottomTab === "branches" ? "No branches yet" : root.bottomTab === "stashes" ? "No stashes (Alt+S puts your changes away)" : "No commits yet"
                                    variant: "caption"
                                    color: Style.Theme.textSecondary
                                    visible: bottomList.count === 0
                                }

                            }

                        }

                    }

                    // Every commit: the unpushed ones (push up to one of them), then the pushed ones.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Style.Theme.surface
                        visible: root.overlay === "commits"

                        ColumnLayout {
                            id: commitKeys

                            anchors.fill: parent
                            anchors.margins: Style.Theme.spacingLg
                            spacing: Style.Theme.spacingSm
                            Keys.onPressed: (event) => {
                                if (event.key === Qt.Key_Down)
                                    root.commitIndex = Math.min(root.commitIndex + 1, root.commitRows.length - 1);
                                else if (event.key === Qt.Key_Up)
                                    root.commitIndex = Math.max(root.commitIndex - 1, 0);
                                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                    root.pushTo(root.commitRows[root.commitIndex]);
                                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Space)
                                    root.showCommitDiff(root.commitRows[root.commitIndex]);
                                else if (event.key === Qt.Key_Escape || event.key === Qt.Key_Left) {
                                    root.overlay = "";
                                    listKeys.forceActiveFocus();
                                } else
                                    return ;
                                commitList.positionViewAtIndex(root.commitIndex, ListView.Contain);
                                event.accepted = true;
                            }

                            Common.CustomText {
                                text: "Commits on " + (root.selected ? root.selected.branch : "")
                                font.bold: true
                            }

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: (root.unpushed.length > 0 ? "↑ commits are only on this computer. Push up to one of them sends it and the ones below it; the ones above stay here." : "Everything is pushed.") + "  → shows what a commit changed."
                                variant: "caption"
                                color: Style.Theme.textSecondary
                            }

                            ListView {
                                id: commitList

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 2
                                model: root.overlay === "commits" ? root.commitRows : []

                                delegate: Common.SelectableItem {
                                    id: commitRow

                                    required property var modelData
                                    required property int index

                                    width: commitList.width
                                    implicitHeight: 32
                                    selected: index === root.commitIndex
                                    onClicked: {
                                        root.commitIndex = commitRow.index;
                                        commitKeys.forceActiveFocus();
                                    }

                                    Common.CustomText {
                                        anchors.left: parent.left
                                        anchors.right: commitPush.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: Style.Theme.spacingMd
                                        text: (commitRow.modelData.pushed ? "   " : "↑  ") + commitRow.modelData.hash + "  " + commitRow.modelData.subject + "  ·  " + commitRow.modelData.when
                                        color: commitRow.modelData.pushed ? Style.Theme.textSecondary : Style.Theme.warning
                                        variant: "caption"
                                        wrapMode: Text.NoWrap
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        id: commitPush

                                        anchors.right: parent.right
                                        anchors.rightMargin: Style.Theme.spacingSm
                                        anchors.verticalCenter: parent.verticalCenter
                                        implicitWidth: commitPushText.implicitWidth + Style.Theme.spacingSm * 2
                                        implicitHeight: commitPushText.implicitHeight + 2
                                        radius: Style.Theme.radiusSm
                                        color: commitPushMouse.containsMouse ? Style.Theme.surface : "transparent"
                                        border.width: 1
                                        border.color: Style.Theme.border
                                        visible: !commitRow.modelData.pushed && (commitRow.selected || commitRow.hovered)

                                        Common.CustomText {
                                            id: commitPushText

                                            anchors.centerIn: parent
                                            text: "Push up to here"
                                            variant: "caption"
                                        }

                                        MouseArea {
                                            id: commitPushMouse

                                            anchors.fill: parent
                                            onClicked: root.pushTo(commitRow.modelData)
                                        }

                                    }

                                }

                            }

                            Common.KeyHints {
                                Layout.fillWidth: true
                                Layout.preferredHeight: implicitHeight
                                leftText: "↑ ↓ Pick"
                                rightText: "→ Show changes  ·  Enter Push up to here  ·  Esc Back"
                            }

                        }

                    }

                    // Stash list, over the details.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Style.Theme.surface
                        visible: root.overlay === "stashes"

                        ColumnLayout {
                            id: stashKeys

                            anchors.fill: parent
                            anchors.margins: Style.Theme.spacingLg
                            spacing: Style.Theme.spacingSm
                            Keys.onPressed: (event) => {
                                if (event.key === Qt.Key_Down)
                                    root.stashIndex = Math.min(root.stashIndex + 1, root.stashes.length - 1);
                                else if (event.key === Qt.Key_Up)
                                    root.stashIndex = Math.max(root.stashIndex - 1, 0);
                                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                    root.stashAction("pop");
                                else if (event.key === Qt.Key_A)
                                    root.stashAction("apply");
                                else if (event.key === Qt.Key_Delete)
                                    root.stashAction("drop");
                                else if (event.key === Qt.Key_Escape) {
                                    root.overlay = "";
                                    listKeys.forceActiveFocus();
                                } else
                                    return ;
                                event.accepted = true;
                            }

                            Common.CustomText {
                                text: "Stashes"
                                font.bold: true
                            }

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: "Changes you put away with Stash. Pop brings them back and removes the stash; Apply keeps it."
                                variant: "caption"
                                color: Style.Theme.textSecondary
                            }

                            ListView {
                                id: stashList

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 2
                                model: root.overlay === "stashes" ? root.stashes : []

                                delegate: Common.SelectableItem {
                                    id: stashRow

                                    required property var modelData
                                    required property int index

                                    width: stashList.width
                                    implicitHeight: stashColumn.implicitHeight + Style.Theme.spacingSm * 2
                                    selected: index === root.stashIndex
                                    onClicked: {
                                        root.stashIndex = stashRow.index;
                                        stashKeys.forceActiveFocus();
                                    }

                                    ColumnLayout {
                                        id: stashColumn

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: Style.Theme.spacingMd
                                        anchors.rightMargin: Style.Theme.spacingMd
                                        spacing: 0

                                        Common.CustomText {
                                            Layout.fillWidth: true
                                            text: stashRow.modelData.message
                                            wrapMode: Text.NoWrap
                                            elide: Text.ElideRight
                                        }

                                        Common.CustomText {
                                            text: stashRow.modelData.ref + "  ·  on " + stashRow.modelData.branch + "  ·  " + stashRow.modelData.when
                                            variant: "caption"
                                            color: Style.Theme.textSecondary
                                        }

                                    }

                                }

                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: Style.Theme.spacingSm

                                Repeater {
                                    model: [["pop", "Pop", "Enter"], ["apply", "Apply", "A"], ["drop", "Delete", "Del"]]

                                    delegate: Rectangle {
                                        id: stashButton

                                        required property var modelData

                                        implicitWidth: stashButtonText.implicitWidth + Style.Theme.spacingMd * 2
                                        implicitHeight: stashButtonText.implicitHeight + Style.Theme.spacingSm * 2
                                        radius: Style.Theme.radiusSm
                                        color: stashButtonMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                                        border.width: 1
                                        border.color: Style.Theme.border

                                        Common.CustomText {
                                            id: stashButtonText

                                            anchors.centerIn: parent
                                            text: stashButton.modelData[1] + "   " + stashButton.modelData[2]
                                            variant: "caption"
                                            color: stashButton.modelData[0] === "drop" ? Style.Theme.error : Style.Theme.textPrimary
                                        }

                                        MouseArea {
                                            id: stashButtonMouse

                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: root.stashAction(stashButton.modelData[0])
                                        }

                                    }

                                }

                            }

                            Common.KeyHints {
                                Layout.fillWidth: true
                                Layout.preferredHeight: implicitHeight
                                leftText: "↑ ↓ Pick"
                                rightText: "Enter Pop  ·  A Apply  ·  Del Delete  ·  Esc Back"
                            }

                        }

                    }

                    // Branch picker, over the details.
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        color: Style.Theme.surface
                        visible: root.overlay === "branches"

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Style.Theme.spacingLg
                            spacing: Style.Theme.spacingSm

                            RowLayout {
                                Layout.fillWidth: true

                                Common.CustomText {
                                    Layout.fillWidth: true
                                    text: root.branchNew ? "New branch from " + (root.selected ? root.selected.branch : "") : "Switch branch"
                                    font.bold: true
                                    wrapMode: Text.NoWrap
                                    elide: Text.ElideRight
                                }

                                // New branch (Ctrl+N): the field then names the new branch.
                                Rectangle {
                                    implicitWidth: newBranchText.implicitWidth + Style.Theme.spacingMd * 2
                                    implicitHeight: newBranchText.implicitHeight + Style.Theme.spacingXs * 2
                                    radius: Style.Theme.radiusSm
                                    color: root.branchNew ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.25) : newBranchMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                                    border.width: 1
                                    border.color: root.branchNew ? Style.Theme.accent : Style.Theme.border

                                    Common.CustomText {
                                        id: newBranchText

                                        anchors.centerIn: parent
                                        text: root.branchNew ? "Back to the list" : "\u{F0415}  New branch   Ctrl+N"
                                        variant: "caption"
                                        color: root.branchNew ? Style.Theme.accent : Style.Theme.textPrimary
                                        wrapMode: Text.NoWrap
                                    }

                                    MouseArea {
                                        id: newBranchMouse

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        onClicked: {
                                            root.branchNew = !root.branchNew;
                                            branchFilter.text = "";
                                            branchFilter.forceActiveFocus();
                                        }
                                    }

                                }

                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: branchFilter.implicitHeight + Style.Theme.spacingSm * 2
                                radius: Style.Theme.radiusSm
                                color: Style.Theme.background
                                border.width: 1
                                border.color: Style.Theme.accent

                                TextInput {
                                    id: branchFilter

                                    anchors.fill: parent
                                    anchors.margins: Style.Theme.spacingSm
                                    color: Style.Theme.textPrimary
                                    font.family: Style.Theme.fontFamily
                                    font.pixelSize: Style.Theme.fontMedium
                                    onTextChanged: root.branchIndex = 0
                                    Keys.onPressed: (event) => {
                                        if (event.key === Qt.Key_Down)
                                            root.branchIndex = Math.min(root.branchIndex + 1, root.branchRows.length - 1);
                                        else if (event.key === Qt.Key_Up)
                                            root.branchIndex = Math.max(root.branchIndex - 1, 0);
                                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                                            root.pickBranch();
                                        else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_N) {
                                            root.branchNew = !root.branchNew;
                                            branchFilter.text = "";
                                        } else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_M)
                                            root.branchAction("merge", false);
                                        else if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_D)
                                            root.branchAction("delete", event.modifiers & Qt.ShiftModifier);
                                        else if (event.key === Qt.Key_Escape && root.branchNew) {
                                            root.branchNew = false;
                                            branchFilter.text = "";
                                        } else if (event.key === Qt.Key_Escape) {
                                            root.overlay = "";
                                            listKeys.forceActiveFocus();
                                        } else
                                            return ;
                                        event.accepted = true;
                                    }

                                    Common.CustomText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: root.branchNew ? "Name of the new branch, e.g. feature-bar" : "Filter, or type a new branch name"
                                        variant: "caption"
                                        color: Style.Theme.textSecondary
                                        visible: branchFilter.text === ""
                                    }

                                }

                            }

                            ListView {
                                id: branchList

                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                model: root.overlay === "branches" ? root.branchRows : []

                                delegate: Common.SelectableItem {
                                    id: branchRow

                                    required property var modelData
                                    required property int index

                                    width: branchList.width
                                    implicitHeight: 34
                                    selected: index === root.branchIndex
                                    onClicked: {
                                        root.branchIndex = branchRow.index;
                                        root.pickBranch();
                                    }

                                    Common.CustomText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.leftMargin: Style.Theme.spacingMd
                                        text: branchRow.modelData.kind === "create" ? "\u{F0415}  Create branch “" + branchRow.modelData.name + "”" : (branchRow.modelData.kind === "remote" ? "\u{F0163}  " : "\u{E725}  ") + branchRow.modelData.name + (root.selected && branchRow.modelData.name === root.selected.branch ? "   (current)" : "")
                                        color: branchRow.modelData.kind === "create" ? Style.Theme.accent : Style.Theme.textPrimary
                                    }

                                    // Merge / Delete, for other branches (hover or selected).
                                    Row {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.rightMargin: Style.Theme.spacingSm
                                        spacing: Style.Theme.spacingSm
                                        visible: branchRow.modelData.kind !== "create" && root.selected && branchRow.modelData.name !== root.selected.branch && (branchRow.selected || branchRow.hovered)

                                        Repeater {
                                            model: branchRow.modelData.kind === "local" ? [["merge", "Merge into " + (root.selected ? root.selected.branch : "")], ["delete", "Delete"]] : [["merge", "Merge into " + (root.selected ? root.selected.branch : "")]]

                                            delegate: Rectangle {
                                                id: branchButton

                                                required property var modelData

                                                implicitWidth: branchButtonText.implicitWidth + Style.Theme.spacingMd * 2
                                                implicitHeight: branchButtonText.implicitHeight + Style.Theme.spacingXs * 2
                                                radius: Style.Theme.radiusSm
                                                color: branchButtonMouse.containsMouse ? Style.Theme.surface : "transparent"
                                                border.width: 1
                                                border.color: Style.Theme.border

                                                Common.CustomText {
                                                    id: branchButtonText

                                                    anchors.centerIn: parent
                                                    text: branchButton.modelData[1]
                                                    variant: "caption"
                                                    color: branchButton.modelData[0] === "delete" ? Style.Theme.error : Style.Theme.textPrimary
                                                }

                                                MouseArea {
                                                    id: branchButtonMouse

                                                    anchors.fill: parent
                                                    onClicked: {
                                                        root.branchIndex = branchRow.index;
                                                        root.branchAction(branchButton.modelData[0], false);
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
                                leftText: root.branchNew ? "Letters, digits, - _ . /" : "↑ ↓ Pick  ·  Ctrl+N New branch"
                                rightText: root.branchNew ? "Enter Create and switch  ·  Esc Back" : "Enter Switch  ·  Alt+M Merge  ·  Alt+D Delete  ·  Esc Back"
                            }

                        }

                    }

                }

            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                leftText: "↑ ↓ Repo  ·  → Files  ·  Tab Message  ·  Type to search  ·  Alt+1 2 3 Panel  ·  Alt+V Neovim  ·  Alt+N New repo  ·  Alt+R Refresh"
                rightText: "Esc Close"
            }

        }

        // "Are you sure?" for actions that can't be undone.
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.85)
            visible: root.pending !== null

            MouseArea {
                anchors.fill: parent
                onClicked: root.answer(false)
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width * 0.6, 460)
                height: confirmKeys.implicitHeight + Style.Theme.spacingLg * 2
                radius: Style.Theme.radiusMd
                color: Style.Theme.surface
                border.width: 1
                border.color: Style.Theme.error

                ColumnLayout {
                    id: confirmKeys

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingLg
                    spacing: Style.Theme.spacingMd
                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Y)
                            root.answer(true);
                        else if (event.key === Qt.Key_Escape || event.key === Qt.Key_N)
                            root.answer(false);
                        else
                            return ;
                        event.accepted = true;
                    }

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: root.pending ? root.pending.text : ""
                    }

                    Common.KeyHints {
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        leftText: "Enter Yes"
                        rightText: "Esc No"
                    }

                }

            }

        }

        // New repo / publish form, over everything.
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.92)
            visible: root.overlay === "new" || root.overlay === "publish"

            MouseArea {
                anchors.fill: parent
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width * 0.7, 520)
                height: form.implicitHeight + Style.Theme.spacingLg * 2
                radius: Style.Theme.radiusMd
                color: Style.Theme.surface
                border.width: 1
                border.color: Style.Theme.border

                ColumnLayout {
                    id: form

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingLg
                    spacing: Style.Theme.spacingSm

                    Common.CustomText {
                        text: root.overlay === "publish" ? "Publish to GitHub" : "New repo"
                        font.pixelSize: Style.Theme.fontLarge
                        font.bold: true
                    }

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: root.overlay === "publish" ? "Creates the repo on GitHub and pushes this project." : "Makes the folder (if it doesn't exist yet) a git repo, creates it on GitHub and pushes everything in it."
                        variant: "caption"
                        color: Style.Theme.textSecondary
                    }

                    Common.CustomText {
                        text: "Folder"
                        variant: "caption"
                        color: Style.Theme.textSecondary
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: folderInput.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusSm
                        color: Style.Theme.background
                        border.width: 1
                        border.color: folderInput.activeFocus ? Style.Theme.accent : Style.Theme.border
                        opacity: root.overlay === "publish" ? 0.6 : 1

                        TextInput {
                            id: folderInput

                            anchors.fill: parent
                            anchors.margins: Style.Theme.spacingSm
                            color: Style.Theme.textPrimary
                            font.family: Style.Theme.fontFamily
                            font.pixelSize: Style.Theme.fontMedium
                            readOnly: root.overlay === "publish"
                            onTextChanged: {
                                if (root.overlay !== "new")
                                    return ;

                                const base = text.replace(/\/+$/, "").split("/").pop();
                                if (!root.formNameEdited)
                                    nameInput.text = base;

                                // Config folders usually want their history elsewhere.
                                root.formSeparate = text.startsWith("~/.config/") || text.includes("/.config/");
                            }
                            KeyNavigation.tab: nameInput
                            Keys.onPressed: (event) => {
                                return root.formKeys(event);
                            }
                        }

                    }

                    Common.CustomText {
                        text: "Name on GitHub"
                        variant: "caption"
                        color: Style.Theme.textSecondary
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: nameInput.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusSm
                        color: Style.Theme.background
                        border.width: 1
                        border.color: nameInput.activeFocus ? Style.Theme.accent : Style.Theme.border

                        TextInput {
                            id: nameInput

                            anchors.fill: parent
                            anchors.margins: Style.Theme.spacingSm
                            color: Style.Theme.textPrimary
                            font.family: Style.Theme.fontFamily
                            font.pixelSize: Style.Theme.fontMedium
                            onTextEdited: root.formNameEdited = true
                            KeyNavigation.tab: root.overlay === "publish" ? nameInput : folderInput
                            Keys.onPressed: (event) => {
                                return root.formKeys(event);
                            }
                        }

                    }

                    // Toggles: Alt+V visibility, Alt+S separate history.
                    Repeater {
                        model: [["v", root.formPrivate ? "\u{F033E}  Private (only you)" : "\u{F06D0}  Public (anyone can see it)", "Alt+V", true], ["s", root.formSeparate ? "\u{F0493}  History in its own folder (~/." + (nameInput.text || "name") + "-git), like qsgit" : "\u{F024B}  Normal repo (.git inside the folder)", "Alt+S", root.overlay === "new"]]

                        delegate: Rectangle {
                            required property var modelData

                            Layout.fillWidth: true
                            implicitHeight: toggleText.implicitHeight + Style.Theme.spacingSm * 2
                            radius: Style.Theme.radiusSm
                            color: toggleMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                            border.width: 1
                            border.color: Style.Theme.border
                            visible: modelData[3]

                            Common.CustomText {
                                id: toggleText

                                anchors.left: parent.left
                                anchors.right: hint.left
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.leftMargin: Style.Theme.spacingMd
                                text: parent.modelData[1]
                                variant: "caption"
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                            }

                            Common.CustomText {
                                id: hint

                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.rightMargin: Style.Theme.spacingMd
                                text: "click or " + parent.modelData[2]
                                variant: "caption"
                                color: Style.Theme.textSecondary
                            }

                            MouseArea {
                                id: toggleMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: {
                                    if (parent.modelData[0] === "v")
                                        root.formPrivate = !root.formPrivate;
                                    else
                                        root.formSeparate = !root.formSeparate;
                                }
                            }

                        }

                    }

                    Common.KeyHints {
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        leftText: "Tab Next field  ·  Alt+V Private/public" + (root.overlay === "new" ? "  ·  Alt+S History folder" : "")
                        rightText: "Enter " + (root.overlay === "publish" ? "Publish" : "Create") + "  ·  Esc Cancel"
                    }

                }

            }

        }

    }

    // Keys in the new repo / publish form.
    function formKeys(event) {
        const alt = event.modifiers & Qt.AltModifier;
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.submitForm();
        } else if (event.key === Qt.Key_Escape) {
            root.overlay = "";
            listKeys.forceActiveFocus();
        } else if (alt && event.key === Qt.Key_V) {
            root.formPrivate = !root.formPrivate;
        } else if (alt && event.key === Qt.Key_S && root.overlay === "new") {
            root.formSeparate = !root.formSeparate;
        } else {
            return ;
        }
        event.accepted = true;
    }

    IpcHandler {
        target: "git"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }
    }

}
