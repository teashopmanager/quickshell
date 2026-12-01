/**
 * GitProjects.qml
 * ------------------------------------------------------------
 * The Projects windows: a small repo picker (Super+G) and a big window for
 * the repo you open. Commit, push, pull, stage, branches and stashes without
 * a terminal.
 *
 * RESPONSIBILITY:
 * - All state and every action (this file is "ctl" in the other files).
 * - Runs git.py: one action at a time, the result as a notification
 *   (staging is quiet).
 * - Two windows: RepoPicker (pick a repo) and RepoView (work in it).
 * - IPC "git": toggle, open, close, openRepo <path>.
 *
 * HOW TO MODIFY:
 * - WINDOW SIZES: pickerWidth / pickerHeightShare and repoWidthShare /
 *   repoHeightShare (share of the screen).
 * - MORE FOLDERS TO SEARCH: "roots" in state/git.json (see git.py).
 * - ADD AN ACTION: a function here, a row in menuActions (the ⋯ menu) and,
 *   for a key, a line in RepoView.handleKey().
 * - TEXTS OF THE DIALOGS: CommitDialog, NameDialog, ConfirmDialog, RepoForm.
 *
 * NOTE:
 * - Files: GitProjects (state + actions), RepoPicker, RepoView (keys),
 *   ChangesSection, CommitsSection, BranchesSection, StashSection,
 *   DiffView, CommitDialog, NameDialog, ConfirmDialog, ActionMenu,
 *   AccountDialog, RepoForm, GitButton, git.py.
 * - Accounts: one Host alias per GitHub account in ~/.ssh/config; the repo
 *   uses one through its remote (git@github-school:me/repo.git). i in the
 *   repo window switches it (see git.py ACCOUNTS).
 * - "dialog" says which dialog is open: "", "commit", "name", "menu",
 *   "account", "new", "publish". "pending" is the open "are you sure?" question.
 *   Whenever one of them changes, the open window gives the keyboard to
 *   the right place (restoreFocus).
 * - Commit takes only the staged files when some are staged, else
 *   everything; during a merge always everything (git.py decides).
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

    // ---- Sizes ----------------------------------------------------------
    property int pickerWidth: 640
    property real pickerHeightShare: 0.62
    property real repoWidthShare: 0.94
    property real repoHeightShare: 0.9

    readonly property string script: Qt.resolvedUrl("git.py").toString().replace("file://", "")
    readonly property var monitor: Hyprland.focusedMonitor
    readonly property int screenWidth: root.monitor ? Math.round(root.monitor.width / (root.monitor.scale || 1)) : 1440
    readonly property int screenHeight: root.monitor ? Math.round(root.monitor.height / (root.monitor.scale || 1)) : 900

    // ---- The picker -----------------------------------------------------
    // Every repo from git.py list.
    property var projects: []
    property string query: ""
    property int selectedIndex: 0
    readonly property var filtered: {
        const words = root.query.toLowerCase().split(/\s+/).filter(w => {
            return w !== "";
        });
        return root.projects.filter(p => {
            const hay = (p.name + " " + p.path + " " + p.branch + " " + p.github).toLowerCase();
            return words.every(w => {
                return hay.includes(w);
            });
        });
    }
    readonly property var selected: root.filtered[root.selectedIndex] || null

    // ---- The open repo --------------------------------------------------
    property string openId: ""
    readonly property var repo: root.projects.find(p => {
        return p.id === root.openId;
    }) || null
    // Files, branches, log and stashes of the open repo (git.py show).
    property var detail: ({})
    // "changes", "commits", "branches" or "stashes" (keys 1-4).
    property string section: "changes"
    readonly property var sections: ["changes", "commits", "branches", "stashes"]
    property int fileIndex: 0
    property int commitIndex: 0
    property int branchIndex: 0
    property int stashIndex: 0
    // true while the diff has the keyboard (→ / Enter in a list, Esc back).
    property bool diffFocus: false
    // The diff on the right: path (key), title, kind (file/commit/stash), lines.
    property var diff: null
    // After staging, the cursor stays on this file.
    property string keepPath: ""

    // Changed files: fully staged first, then the rest (group drives the headers).
    readonly property var files: {
        const list = (root.detail.files || []).map(f => {
            return Object.assign({
                "group": f.staged && !f.unstaged ? "staged" : "unstaged"
            }, f);
        });
        return list.filter(f => {
            return f.group === "staged";
        }).concat(list.filter(f => {
            return f.group === "unstaged";
        }));
    }
    readonly property int stagedCount: root.files.filter(f => {
        return f.staged;
    }).length
    readonly property bool allStaged: root.files.length > 0 && root.files.every(f => {
        return f.group === "staged";
    })
    readonly property var unpushed: root.detail.unpushed || []
    // Commits: the unpushed ones first, then the pushed ones.
    readonly property var commitRows: {
        const local = {};
        for (const c of root.unpushed)
            local[c.hash] = true;

        return root.unpushed.map(c => {
            return Object.assign({
                "pushed": false
            }, c);
        }).concat((root.detail.log || []).filter(c => {
            return !local[c.hash];
        }).map(c => {
            return Object.assign({
                "pushed": true
            }, c);
        }));
    }
    readonly property var branchRows: {
        const b = root.detail.branches || {
            "local": [],
            "remote": []
        };
        return b.local.map(name => {
            return {
                "kind": "local",
                "name": name
            };
        }).concat(b.remote.map(name => {
            return {
                "kind": "remote",
                "name": name
            };
        }));
    }
    readonly property var stashes: root.detail.stashes || []
    // Add to / undo the last commit only while it isn't pushed.
    readonly property bool canChangeLast: root.repo !== null && root.repo.hasCommits && root.detail.headPushed === false

    // ---- Dialogs and actions --------------------------------------------
    // "", "commit", "name", "menu", "new", "publish"
    property string dialog: ""
    // The "are you sure?" question: text, label, args.
    property var pending: null
    // Commit dialog: the message survives a failed commit.
    property string commitDraft: ""
    property bool commitPush: false
    property bool commitAmend: false
    // GitHub accounts (Host aliases in ~/.ssh/config): alias, identity, login.
    property var accounts: []
    property int accountIndex: 0
    // true until the first list after opening: then the cursor starts on
    // the account in use; later reloads (after a test) keep the cursor.
    property bool accountsFresh: false
    // Name dialog: "branch" (new branch) or "stash" (stash name).
    property string nameKind: ""
    property bool busy: false
    property string busyText: ""
    property bool actionQuiet: false

    // The ⋯ menu (also ?): [id, label, key, danger].
    readonly property var menuActions: {
        const r = root.repo;
        if (!r)
            return [];

        const a = [["commit", "Commit…", "c", false], ["fetch", "Fetch", "f", false], ["pull", "Pull", "p", false]];
        if (r.remote)
            a.push(["push", "Push", "P", false]);
        else
            a.push(["publish", "Publish to GitHub…", "u", false]);
        if (root.files.length > 0)
            a.push(["stageall", root.allStaged ? "Unstage all" : "Stage all", "a", false], ["stash", "Stash the changes…", "s", false], ["discardall", "Discard all changes", "D", true]);

        if (root.canChangeLast)
            a.push(["amend", "Add to last commit…", "e", false], ["undo", "Undo last commit", "x", false]);

        a.push(["newbranch", "New branch…", "n", false]);
        if (r.account && r.account.kind !== "")
            a.push(["account", "Switch account…", "i", false]);
        if (root.detail.merging === true)
            a.push(["abortmerge", "Abort merge", "", true]);

        a.push(["editor", "Open in Neovim", "v", false], ["folder", "Open folder", "o", false]);
        if (r.github)
            a.push(["github", "Open on GitHub", "g", false]);

        a.push(["newrepo", "New repo…", "", false]);
        return a;
    }

    // ---- Open, close, move between the windows --------------------------
    function open() {
        root.dialog = "";
        root.pending = null;
        root.openId = "";
        root.query = "";
        repoPopup.close();
        pickerPopup.open();
        picker.restoreFocus();
        root.refresh(false);
        // Then again with fetch, so ↑ ↓ counts are fresh.
        fetchTimer.restart();
    }

    function close() {
        pickerPopup.close();
        repoPopup.close();
    }

    function toggle() {
        if (pickerPopup.isOpen || repoPopup.isOpen)
            root.close();
        else
            root.open();
    }

    function openRepo(id) {
        if (!id)
            return;

        if (id !== root.openId) {
            root.detail = {};
            root.diff = null;
            root.fileIndex = 0;
            root.commitIndex = 0;
            root.branchIndex = 0;
            root.stashIndex = 0;
        }
        root.openId = id;
        root.section = "changes";
        root.diffFocus = false;
        root.dialog = "";
        root.pending = null;
        pickerPopup.close();
        repoPopup.open();
        repoView.restoreFocus();
        root.loadDetail();
    }

    function backToPicker() {
        const id = root.openId;
        root.dialog = "";
        root.pending = null;
        repoPopup.close();
        pickerPopup.open();
        picker.restoreFocus();
        root.select(root.filtered.findIndex(p => {
            return p.id === id;
        }));
        root.refresh(false);
    }

    function select(index) {
        if (root.filtered.length === 0)
            return;

        root.selectedIndex = Math.max(0, Math.min(index, root.filtered.length - 1));
    }

    function refresh(fetch) {
        listProc.command = ["python3", root.script, "list"].concat(fetch ? ["--fetch"] : []);
        if (!listProc.running)
            listProc.running = true;
    }

    function loadDetail() {
        if (!root.openId)
            return;

        showProc.command = ["python3", root.script, "show", root.openId];
        if (!showProc.running)
            showProc.running = true;
        else
            detailTimer.restart();
    }

    // The diff follows the selected file / commit / stash.
    function loadDiff() {
        let args = null;
        let key = "";
        let title = "";
        let kind = "";
        if (root.section === "changes" && root.files[root.fileIndex]) {
            const f = root.files[root.fileIndex];
            key = f.path;
            title = f.path;
            kind = "file";
            args = ["diff", root.openId, f.path];
        } else if (root.section === "commits" && root.commitRows[root.commitIndex]) {
            const c = root.commitRows[root.commitIndex];
            key = c.hash;
            title = c.hash + "  " + c.subject;
            kind = "commit";
            args = ["commitdiff", root.openId, c.hash];
        } else if (root.section === "stashes" && root.stashes[root.stashIndex]) {
            const s = root.stashes[root.stashIndex];
            key = s.ref;
            title = s.ref + "  " + s.message;
            kind = "stash";
            args = ["stashdiff", root.openId, s.ref];
        }
        if (!args || !root.openId) {
            root.diff = null;
            return;
        }
        if (!root.diff || root.diff.path !== key || root.diff.kind !== kind)
            root.diff = {
                "path": key,
                "title": title,
                "kind": kind,
                "lines": ["Loading…"]
            };

        diffProc.command = ["python3", root.script].concat(args);
        if (!diffProc.running)
            diffProc.running = true;
        else
            diffTimer.restart();
    }

    function setSection(name) {
        if (root.sections.indexOf(name) < 0)
            return;

        root.section = name;
        root.diffFocus = false;
    }

    // Moves the cursor of the current section by delta rows.
    function move(delta) {
        const clamp = (value, count) => {
            return Math.max(0, Math.min(value, count - 1));
        };
        if (root.section === "changes")
            root.fileIndex = clamp(root.fileIndex + delta, root.files.length);
        else if (root.section === "commits")
            root.commitIndex = clamp(root.commitIndex + delta, root.commitRows.length);
        else if (root.section === "branches")
            root.branchIndex = clamp(root.branchIndex + delta, root.branchRows.length);
        else
            root.stashIndex = clamp(root.stashIndex + delta, root.stashes.length);
    }

    // Runs one git.py action; quiet: no notification on success.
    function act(label, args, quiet) {
        if (root.busy)
            return;

        root.busy = true;
        root.busyText = label;
        root.actionQuiet = quiet === true;
        actionProc.command = ["python3", root.script].concat(args);
        actionProc.running = true;
    }

    // Asks before an action that can't be undone (Enter yes, Esc no).
    function confirm(text, label, args) {
        root.dialog = "";
        root.pending = {
            "text": text,
            "label": label,
            "args": args
        };
    }

    function answer(yes) {
        const p = root.pending;
        root.pending = null;
        if (yes && p)
            root.act(p.label, p.args);
    }

    function notify(title, text, critical) {
        Quickshell.execDetached(["notify-send", "-a", "Projects"].concat(critical ? ["-u", "critical"] : []).concat([title, text]));
    }

    // ---- Commit ---------------------------------------------------------
    function openCommit(amend) {
        if (!root.repo)
            return;

        root.commitAmend = amend === true && root.canChangeLast;
        root.commitPush = false;
        root.dialog = "commit";
    }

    // Returns an error text, or "" when the commit started.
    function commitNow(message) {
        const text = message.trim();
        root.commitDraft = message;
        if (!root.commitAmend && text === "")
            return "Write a message first";

        if (!root.commitAmend && root.files.length === 0)
            return "Nothing to commit";

        const push = root.commitPush && root.repo.remote ? ["--push"] : [];
        if (root.commitAmend)
            root.act(push.length ? "Changing the last commit and pushing…" : "Changing the last commit…", ["amend", root.openId, text].concat(push));
        else
            root.act(push.length ? "Committing and pushing…" : "Committing…", ["commit", root.openId, text].concat(push));
        root.dialog = "";
        return "";
    }

    // ---- Changes --------------------------------------------------------
    // Stage the file, or unstage it when it is fully staged.
    function toggleStage(index) {
        const f = root.files[index];
        if (!f)
            return;

        root.fileIndex = index;
        root.keepPath = f.path;
        const unstage = f.group === "staged";
        root.act(unstage ? "Unstaging…" : "Staging…", [unstage ? "unstage" : "stage", root.openId, f.path], true);
    }

    // Stage everything, or unstage everything when all is staged.
    function stageAll() {
        if (root.files.length === 0)
            return;

        const f = root.files[root.fileIndex];
        root.keepPath = f ? f.path : "";
        root.act(root.allStaged ? "Unstaging…" : "Staging…", [root.allStaged ? "unstage" : "stage", root.openId], true);
    }

    function discardFile(index) {
        const f = root.files[index === undefined ? root.fileIndex : index];
        if (f)
            root.confirm("Discard the changes in " + f.path + "?" + (f.status === "A" ? "\nIt's a new file, so it is deleted." : "") + "\nThis can't be undone.", "Discarding…", ["discard", root.openId, f.path]);
    }

    function discardAll() {
        if (root.files.length > 0)
            root.confirm("Discard all " + root.files.length + " changes in " + root.repo.name + "?\nNew files are deleted. This can't be undone.", "Discarding…", ["discard", root.openId]);
    }

    function undoCommit() {
        if (root.canChangeLast)
            root.act("Undoing the last commit…", ["undo", root.openId]);
    }

    // ---- Commits --------------------------------------------------------
    // Pushes the commit and the ones before it; later ones stay local.
    function pushTo(commit) {
        if (commit && !commit.pushed)
            root.act("Pushing…", ["pushto", root.openId, commit.hash]);
    }

    // ---- Branches -------------------------------------------------------
    function switchBranch(row) {
        if (row && root.repo && row.name !== root.repo.branch)
            root.act("Switching…", ["switch", root.openId, row.name]);
    }

    function mergeBranch(row) {
        if (row && root.repo && row.name !== root.repo.branch)
            root.confirm("Merge " + row.name + " into " + root.repo.branch + "?", "Merging…", ["merge", root.openId, row.name]);
    }

    function deleteBranch(row, force) {
        if (!row || row.kind !== "local" || !root.repo || row.name === root.repo.branch)
            return;

        root.confirm(force ? "Delete " + row.name + " even if it isn't merged?\nIts unmerged commits are lost." : "Delete the branch " + row.name + "?", "Deleting branch…", ["deletebranch", root.openId, row.name].concat(force ? ["--force"] : []));
    }

    // ---- Stashes --------------------------------------------------------
    function stashAction(what) {
        const s = root.stashes[root.stashIndex];
        if (!s)
            return;

        if (what === "drop")
            root.confirm("Delete " + s.ref + " (" + s.message + ")?\nThis can't be undone.", "Deleting stash…", ["stashdrop", root.openId, s.ref]);
        else
            root.act(what === "pop" ? "Popping stash…" : "Applying stash…", ["stashapply", root.openId, s.ref].concat(what === "pop" ? ["--pop"] : []));
    }

    // ---- Name dialog (new branch, stash name) ---------------------------
    function askName(kind) {
        if (kind === "stash" && root.files.length === 0)
            return;

        root.nameKind = kind;
        root.dialog = "name";
    }

    // Returns an error text, or "" when done.
    function submitName(text) {
        const name = text.trim();
        if (root.nameKind === "branch") {
            if (!/^[\w.\-/]+$/.test(name))
                return "Letters, digits and - _ . / only";

            root.act("Creating branch…", ["newbranch", root.openId, name]);
        } else {
            root.act("Stashing…", ["stash", root.openId, name]);
        }
        root.dialog = "";
        return "";
    }

    // ---- Accounts ---------------------------------------------------------
    function openAccounts() {
        if (!root.repo || !root.repo.github)
            return;
        root.accountsFresh = true;
        root.loadAccounts();
        root.dialog = "account";
    }

    function loadAccounts() {
        accountsProc.command = ["python3", root.script, "accounts"];
        if (!accountsProc.running)
            accountsProc.running = true;
    }

    // Push / pull this repo with that account (git.py checks access first).
    function setAccount(alias) {
        if (!root.repo || !alias)
            return;
        if (root.repo.account && root.repo.account.alias === alias) {
            root.dialog = "";
            return;
        }
        root.act("Switching account…", ["setaccount", root.openId, alias]);
        root.dialog = "";
    }

    // ssh -T: which GitHub user the alias belongs to.
    function testAccount(alias) {
        if (alias)
            root.act("Testing " + alias + "…", ["testaccount", alias]);
    }

    // "teashopmanager", or a warning when the repo can't push.
    function accountText(p) {
        const a = p && p.account;
        if (!a || a.kind === "")
            return "";
        if (a.kind === "https")
            return a.hasLogin ? "HTTPS (gh login)" : "⚠ No login (HTTPS)";
        return a.login || a.alias;
    }

    function accountColor(p) {
        const a = p && p.account;
        if (a && a.kind === "https" && !a.hasLogin)
            return Style.Theme.error;
        return Style.Theme.textSecondary;
    }

    // ---- New repo / publish ---------------------------------------------
    function submitForm(mode, folder, name, isPrivate, separate) {
        const visibility = isPrivate ? "private" : "public";
        if (mode === "publish")
            root.act("Publishing…", ["publish", root.openId, name, visibility]);
        else
            root.act("Creating repo…", ["create", folder, name, visibility, separate ? "separate" : "normal"]);
        root.dialog = "";
    }

    // ---- Open elsewhere -------------------------------------------------
    // Neovim in kitty, in the repo. Repos with their history in its own
    // folder get GIT_DIR / GIT_WORK_TREE so git plugins find it.
    function openEditor() {
        const p = root.repo;
        if (!p)
            return;

        const env = p.kind === "separate" ? ["env", "GIT_DIR=" + p.gitDir, "GIT_WORK_TREE=" + p.workTree] : [];
        Quickshell.execDetached(env.concat(["kitty", "--directory", p.workTree, "nvim", "."]));
        root.close();
    }

    function openFolder() {
        if (root.repo)
            Quickshell.execDetached(["xdg-open", root.repo.workTree]);
    }

    function openGithub() {
        if (root.repo && root.repo.github)
            Quickshell.execDetached(["xdg-open", "https://github.com/" + root.repo.github]);
    }

    // Every menu row and button ends up here.
    function doAction(what) {
        if (what === "newrepo") {
            root.backToPicker();
            root.dialog = "new";
            return;
        }
        if (!root.repo)
            return;

        root.dialog = "";
        if (what === "account")
            root.openAccounts();
        else if (what === "commit")
            root.openCommit(false);
        else if (what === "amend")
            root.openCommit(true);
        else if (what === "fetch")
            root.refresh(true);
        else if (what === "pull")
            root.act("Pulling…", ["pull", root.openId]);
        else if (what === "push")
            root.act("Pushing…", ["push", root.openId]);
        else if (what === "publish")
            root.dialog = "publish";
        else if (what === "stageall")
            root.stageAll();
        else if (what === "stash")
            root.askName("stash");
        else if (what === "discardall")
            root.discardAll();
        else if (what === "undo")
            root.undoCommit();
        else if (what === "newbranch")
            root.askName("branch");
        else if (what === "abortmerge")
            root.confirm("Abort the merge?\nEverything goes back to before the merge.", "Aborting merge…", ["abortmerge", root.openId]);
        else if (what === "editor")
            root.openEditor();
        else if (what === "folder")
            root.openFolder();
        else if (what === "github")
            root.openGithub();
    }

    // ---- Texts used by several views ------------------------------------
    function syncText(p) {
        if (!p)
            return "";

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

    // Short status: ●3 changed, ↑ to push, ↓ to pull.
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

    onQueryChanged: root.select(0)
    onSectionChanged: diffTimer.restart()
    onFileIndexChanged: diffTimer.restart()
    onCommitIndexChanged: diffTimer.restart()
    onStashIndexChanged: diffTimer.restart()
    onDialogChanged: {
        if (repoPopup.isOpen)
            repoView.restoreFocus();
        else if (pickerPopup.isOpen)
            picker.restoreFocus();
    }
    onPendingChanged: {
        if (repoPopup.isOpen)
            repoView.restoreFocus();
    }

    Timer {
        id: fetchTimer

        interval: 400
        onTriggered: root.refresh(true)
    }

    Timer {
        id: detailTimer

        interval: 120
        onTriggered: root.loadDetail()
    }

    Timer {
        id: diffTimer

        interval: 80
        onTriggered: root.loadDiff()
    }

    Process {
        id: listProc

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    return;
                }
                if (!data.ok) {
                    root.notify("Projects", data.error, true);
                    return;
                }
                const id = root.selected ? root.selected.id : "";
                root.projects = data.projects;
                const index = root.filtered.findIndex(p => {
                    return p.id === id;
                });
                root.select(index >= 0 ? index : 0);
            }
        }
    }

    Process {
        id: showProc

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    return;
                }
                if (!data.ok || data.id !== root.openId)
                    return;

                root.detail = data;
                // Keep the cursor on the same file after staging.
                const kept = root.keepPath ? root.files.findIndex(f => {
                    return f.path === root.keepPath;
                }) : -1;
                root.keepPath = "";
                root.fileIndex = kept >= 0 ? kept : Math.min(root.fileIndex, Math.max(0, root.files.length - 1));
                root.commitIndex = Math.min(root.commitIndex, Math.max(0, root.commitRows.length - 1));
                root.branchIndex = Math.min(root.branchIndex, Math.max(0, root.branchRows.length - 1));
                root.stashIndex = Math.min(root.stashIndex, Math.max(0, root.stashes.length - 1));
                diffTimer.restart();
            }
        }
    }

    Process {
        id: diffProc

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    return;
                }
                if (root.diff && data.path === root.diff.path)
                    root.diff = {
                        "path": root.diff.path,
                        "title": root.diff.title,
                        "kind": root.diff.kind,
                        "lines": data.ok ? data.lines.concat(data.truncated ? ["… (only the first 3000 lines)"] : []) : [data.error]
                    };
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
                        root.notify(root.repo ? root.repo.name : "Projects", data.message, false);

                    if (data.message.startsWith("Committed") || data.message.startsWith("Changed the last"))
                        root.commitDraft = "";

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
                if (root.dialog === "account")
                    root.loadAccounts();
            }
        }
    }

    Process {
        id: accountsProc

        stdout: StdioCollector {
            onStreamFinished: {
                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    return;
                }
                if (!data.ok)
                    return;
                root.accounts = data.accounts;
                if (root.accountsFresh) {
                    // Start on the account the repo uses now.
                    const current = root.repo && root.repo.account ? root.repo.account.alias : "";
                    root.accountIndex = Math.max(0, data.accounts.findIndex(a => a.alias === current));
                    root.accountsFresh = false;
                }
            }
        }
    }

    // The small window: pick a repo.
    Common.CenteredPopup {
        id: pickerPopup

        contentWidth: root.pickerWidth
        contentHeight: Math.round(root.screenHeight * root.pickerHeightShare)

        RepoPicker {
            id: picker

            anchors.fill: parent
            ctl: root
        }
    }

    // The big window: one repo.
    Common.CenteredPopup {
        id: repoPopup

        contentWidth: Math.round(root.screenWidth * root.repoWidthShare)
        contentHeight: Math.round(root.screenHeight * root.repoHeightShare)

        RepoView {
            id: repoView

            anchors.fill: parent
            ctl: root
            active: repoPopup.windowActive
        }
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

        // Opens a repo directly, e.g. qs ipc call git openRepo ~/Projects/demo
        function openRepo(path: string): void {
            const full = path.replace(/^~/, Quickshell.env("HOME")).replace(/\/+$/, "");
            root.open();
            pendingOpen.path = full;
            pendingOpen.restart();
        }
    }

    // openRepo waits until the list is loaded.
    Timer {
        id: pendingOpen

        property string path: ""

        interval: 300
        repeat: true
        onTriggered: {
            if (listProc.running)
                return;

            stop();
            const p = root.projects.find(x => {
                return x.id === path;
            });
            if (p)
                root.openRepo(p.id);
            else
                root.notify("Projects", "No repo at " + path, true);
        }
    }
}
