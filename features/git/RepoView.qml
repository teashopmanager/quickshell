/**
 * RepoView.qml
 * ------------------------------------------------------------
 * The big Projects window: one repo. A header (back, name, branch, Fetch /
 * Pull / Push, ⋯), a sidebar with the sections, the section itself and
 * the keys that work right now at the bottom.
 *
 * HOW TO MODIFY:
 * - KEYS: handleKey() - every key of the window is here.
 * - SECTIONS: navRows (sidebar) + the StackLayout (same order as
 *   ctl.sections). ADD A SECTION: a file like StashSection.qml, a row in
 *   navRows, an item in the StackLayout, its name in ctl.sections.
 * - FOOTER TEXT: hintText().
 *
 * NOTE:
 * - ↑ ↓ (or j k) only move inside the open section; Esc goes back to the
 *   repo list (or out of the diff first).
 * - Keys: 1-4 / Tab section, c commit, f fetch, p pull, P push,
 *   n new branch, i switch account (identity), e add to last commit,
 *   x undo last commit, v Neovim,
 *   o folder, g GitHub, u publish, ? or . the ⋯ menu.
 *   Changes: Space stage, a stage all, d discard, D discard all, s stash.
 *   Commits: Enter push up to here. Branches: Enter switch, m merge,
 *   d delete, D delete even if not merged. Stashes: Enter pop, a apply,
 *   d delete, s stash. → (or Enter) scrolls the diff.
 * - Only one item has the keyboard: "keys", or the open dialog
 *   (restoreFocus picks it).
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Item {
    id: view

    property var ctl
    // false while the window is closed: lists are emptied then.
    property bool active: true
    readonly property var navRows: [["changes", "Changes", view.ctl.files.length, "1"], ["commits", "Commits", view.ctl.unpushed.length > 0 ? "↑" + view.ctl.unpushed.length : view.ctl.commitRows.length, "2"], ["branches", "Branches", view.ctl.branchRows.length, "3"], ["stashes", "Stashes", view.ctl.stashes.length, "4"]]
    readonly property var openRows: [["editor", "\u{E7C5}  Neovim", "v"], ["folder", "\u{F024B}  Folder", "o"], ["github", "\u{F02A4}  GitHub", "g"]]

    function restoreFocus() {
        const d = view.ctl.dialog;
        if (view.ctl.pending)
            confirmDialog.forceActiveFocus();
        else if (d === "commit")
            commitDialog.start();
        else if (d === "name")
            nameDialog.start();
        else if (d === "menu")
            actionMenu.start();
        else if (d === "account")
            accountDialog.start();
        else if (d === "publish")
            publishForm.start("publish", view.ctl.repo ? view.ctl.repo.path : "", view.ctl.repo ? view.ctl.repo.name : "");
        else
            keys.forceActiveFocus();
    }

    // The diff of the section that is open.
    function currentDiff() {
        if (view.ctl.section === "commits")
            return commitsSection.diffView;

        if (view.ctl.section === "stashes")
            return stashSection.diffView;

        return changesSection.diffView;
    }

    function hintText() {
        if (view.ctl.diffFocus)
            return "↑ ↓ Scroll  ·  PgUp PgDn Page  ·  Esc / ← Back to the list";

        const s = view.ctl.section;
        if (s === "changes")
            return "↑ ↓ File  ·  Space Stage  ·  a All  ·  c Commit  ·  d Discard  ·  s Stash  ·  → Diff";

        if (s === "commits")
            return "↑ ↓ Commit  ·  Enter Push up to here (↑ ones)  ·  e Add to last  ·  x Undo last  ·  → Diff";

        if (s === "branches")
            return "↑ ↓ Branch  ·  Enter Switch  ·  n New  ·  m Merge into current  ·  d Delete";

        return "↑ ↓ Stash  ·  Enter Pop  ·  a Apply  ·  d Delete  ·  s Stash changes  ·  → Diff";
    }

    function handleKey(event) {
        const c = view.ctl;
        const key = event.key;
        const t = event.text;
        const ctrl = event.modifiers & Qt.ControlModifier;
        const enter = key === Qt.Key_Return || key === Qt.Key_Enter;
        const up = key === Qt.Key_Up || t === "k";
        const down = key === Qt.Key_Down || t === "j";
        if (ctrl || (event.modifiers & Qt.AltModifier))
            return;

        // Back: out of the diff, else to the repo list.
        if (key === Qt.Key_Escape || (key === Qt.Key_Left && c.diffFocus)) {
            if (c.diffFocus)
                c.diffFocus = false;
            else
                c.backToPicker();
        } else if (c.diffFocus && (up || down)) {
            view.currentDiff().scrollLines(down ? 3 : -3);
        } else if (c.diffFocus && (key === Qt.Key_PageDown || key === Qt.Key_PageUp || key === Qt.Key_Space)) {
            view.currentDiff().scrollPage(key === Qt.Key_PageUp ? -1 : 1);
        } else if (key >= Qt.Key_1 && key <= Qt.Key_4) {
            c.setSection(c.sections[key - Qt.Key_1]);
        } else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
            const i = c.sections.indexOf(c.section);
            c.setSection(c.sections[(i + (key === Qt.Key_Tab ? 1 : 3)) % 4]);
        } else if (up || down) {
            c.move(down ? 1 : -1);
        } else if (key === Qt.Key_PageDown || key === Qt.Key_PageUp) {
            c.move(key === Qt.Key_PageDown ? 10 : -10);
        } else if (key === Qt.Key_Right && c.diff && c.section !== "branches") {
            c.diffFocus = true;
        } else if (t === "?" || t === ".") {
            c.dialog = "menu";
        } else if (t === "c") {
            c.openCommit(false);
        } else if (t === "f") {
            c.refresh(true);
        } else if (t === "p") {
            c.doAction("pull");
        } else if (t === "P") {
            c.doAction(c.repo && c.repo.remote ? "push" : "publish");
        } else if (t === "u" && c.repo && !c.repo.remote) {
            c.doAction("publish");
        } else if (t === "n") {
            c.askName("branch");
        } else if (t === "i") {
            c.openAccounts();
        } else if (t === "e") {
            c.openCommit(true);
        } else if (t === "x") {
            c.undoCommit();
        } else if (t === "v") {
            c.openEditor();
        } else if (t === "o") {
            c.openFolder();
        } else if (t === "g") {
            c.openGithub();
        } else if (c.section === "changes") {
            if (key === Qt.Key_Space)
                c.toggleStage(c.fileIndex);
            else if (t === "a")
                c.stageAll();
            else if (t === "d" || key === Qt.Key_Delete)
                c.discardFile();
            else if (t === "D")
                c.discardAll();
            else if (t === "s")
                c.askName("stash");
            else if (enter && c.diff)
                c.diffFocus = true;
            else
                return;
        } else if (c.section === "commits") {
            const row = c.commitRows[c.commitIndex];
            if (enter && row && !row.pushed)
                c.pushTo(row);
            else if (enter && c.diff)
                c.diffFocus = true;
            else
                return;
        } else if (c.section === "branches") {
            const row = c.branchRows[c.branchIndex];
            if (enter)
                c.switchBranch(row);
            else if (t === "m")
                c.mergeBranch(row);
            else if (t === "d" || key === Qt.Key_Delete)
                c.deleteBranch(row, false);
            else if (t === "D")
                c.deleteBranch(row, true);
            else
                return;
        } else if (c.section === "stashes") {
            if (enter)
                c.stashAction("pop");
            else if (t === "a")
                c.stashAction("apply");
            else if (t === "d" || key === Qt.Key_Delete)
                c.stashAction("drop");
            else if (t === "s")
                c.askName("stash");
            else
                return;
        } else {
            return;
        }
        event.accepted = true;
    }

    ColumnLayout {
        id: keys

        anchors.fill: parent
        spacing: Style.Theme.spacingMd
        Keys.onPressed: event => {
            return view.handleKey(event);
        }

        // ---- Header -----------------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: Style.Theme.spacingMd

            GitButton {
                label: "←  Projects"
                keyText: "Esc"
                onClicked: view.ctl.backToPicker()
            }

            ColumnLayout {
                spacing: 0

                Common.CustomText {
                    text: view.ctl.repo ? view.ctl.repo.name : ""
                    font.pixelSize: Style.Theme.fontLarge
                    font.bold: true
                    wrapMode: Text.NoWrap
                }

                Common.CustomText {
                    text: view.ctl.repo ? view.ctl.repo.path + (view.ctl.repo.github ? "  ·  " + view.ctl.repo.github : "") : ""
                    variant: "caption"
                    color: Style.Theme.textSecondary
                    wrapMode: Text.NoWrap
                }
            }

            // Branch chip: opens the branches.
            GitButton {
                label: "\u{E725}  " + (view.ctl.repo ? view.ctl.repo.branch : "") + "  ▾"
                keyText: "3"
                onClicked: view.ctl.setSection("branches")
            }

            // Account chip: which GitHub account pushes this repo (i switches).
            GitButton {
                visible: view.ctl.accountText(view.ctl.repo) !== ""
                label: "\u{F0004}  " + view.ctl.accountText(view.ctl.repo) + "  ▾"
                keyText: "i"
                labelColor: view.ctl.accountText(view.ctl.repo).startsWith("⚠") ? Style.Theme.error : Style.Theme.textPrimary
                onClicked: view.ctl.openAccounts()
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: view.ctl.busy ? view.ctl.busyText : view.ctl.syncText(view.ctl.repo)
                color: view.ctl.busy ? Style.Theme.accent : view.ctl.repo && (view.ctl.repo.ahead > 0 || view.ctl.repo.behind > 0) ? Style.Theme.accent : Style.Theme.textSecondary
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
            }

            GitButton {
                label: "Fetch"
                keyText: "f"
                dim: view.ctl.busy
                onClicked: view.ctl.refresh(true)
            }

            GitButton {
                visible: view.ctl.repo !== null && view.ctl.repo.remote !== ""
                label: view.ctl.repo && view.ctl.repo.behind > 0 ? "Pull ↓" + view.ctl.repo.behind : "Pull"
                keyText: "p"
                primary: view.ctl.repo !== null && view.ctl.repo.behind > 0
                dim: view.ctl.busy
                onClicked: view.ctl.doAction("pull")
            }

            GitButton {
                visible: view.ctl.repo !== null && view.ctl.repo.remote !== ""
                label: view.ctl.repo && view.ctl.repo.ahead > 0 ? "Push ↑" + view.ctl.repo.ahead : "Push"
                keyText: "P"
                primary: view.ctl.repo !== null && (view.ctl.repo.ahead > 0 || !view.ctl.repo.upstream)
                dim: view.ctl.busy
                onClicked: view.ctl.doAction("push")
            }

            GitButton {
                visible: view.ctl.repo !== null && view.ctl.repo.remote === ""
                label: "Publish to GitHub"
                keyText: "u"
                primary: true
                dim: view.ctl.busy
                onClicked: view.ctl.doAction("publish")
            }

            GitButton {
                label: "⋯"
                keyText: "?"
                onClicked: view.ctl.dialog = "menu"
            }
        }

        // A merge with conflicts is going on.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: mergeRow.implicitHeight + Style.Theme.spacingSm * 2
            radius: Style.Theme.radiusSm
            color: Style.Theme.tint(Style.Theme.surface, Style.Theme.warning, 0.2)
            visible: view.ctl.detail.merging === true

            RowLayout {
                id: mergeRow

                anchors.fill: parent
                anchors.margins: Style.Theme.spacingSm
                spacing: Style.Theme.spacingSm

                Common.CustomText {
                    Layout.fillWidth: true
                    text: "Merge in progress" + (view.ctl.detail.conflicts > 0 ? ": " + view.ctl.detail.conflicts + " file(s) with conflicts (U). Fix them in Neovim (v), then commit (c)." : ": everything is fixed, commit (c) to finish.")
                    color: Style.Theme.warning
                }

                GitButton {
                    label: "Abort merge"
                    labelColor: Style.Theme.warning
                    onClicked: view.ctl.doAction("abortmerge")
                }
            }
        }

        // ---- Sidebar + section ------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Style.Theme.spacingLg

            ColumnLayout {
                Layout.preferredWidth: 210
                Layout.maximumWidth: 210
                Layout.fillHeight: true
                spacing: Style.Theme.spacingXs

                Repeater {
                    model: view.navRows

                    delegate: Rectangle {
                        id: nav

                        required property var modelData
                        readonly property bool current: view.ctl.section === nav.modelData[0]

                        Layout.fillWidth: true
                        implicitHeight: navRow.implicitHeight + Style.Theme.spacingMd * 2
                        radius: Style.Theme.radiusSm
                        color: nav.current ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.25) : navMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                        RowLayout {
                            id: navRow

                            anchors.fill: parent
                            anchors.leftMargin: Style.Theme.spacingMd
                            anchors.rightMargin: Style.Theme.spacingMd
                            spacing: Style.Theme.spacingSm

                            // The key, the name, the count.
                            Common.CustomText {
                                Layout.preferredWidth: 14
                                text: nav.modelData[3]
                                variant: "caption"
                                color: Style.Theme.textSecondary
                            }

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: nav.modelData[1]
                                font.bold: nav.current
                                color: nav.current ? Style.Theme.accent : Style.Theme.textPrimary
                                wrapMode: Text.NoWrap
                            }

                            Common.CustomText {
                                text: String(nav.modelData[2])
                                color: String(nav.modelData[2]).startsWith("↑") ? Style.Theme.warning : Style.Theme.textSecondary
                            }
                        }

                        MouseArea {
                            id: navMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                view.ctl.setSection(nav.modelData[0]);
                                keys.forceActiveFocus();
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: Style.Theme.spacingSm
                    Layout.bottomMargin: Style.Theme.spacingSm
                    implicitHeight: 1
                    color: Style.Theme.border
                }

                Repeater {
                    model: view.openRows

                    delegate: Rectangle {
                        id: openRow

                        required property var modelData

                        Layout.fillWidth: true
                        implicitHeight: openText.implicitHeight + Style.Theme.spacingSm * 2
                        radius: Style.Theme.radiusSm
                        color: openMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                        visible: openRow.modelData[0] !== "github" || (view.ctl.repo !== null && view.ctl.repo.github !== "")

                        Common.CustomText {
                            id: openText

                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: Style.Theme.spacingMd
                            text: openRow.modelData[1]
                            color: Style.Theme.textSecondary
                        }

                        Common.CustomText {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.rightMargin: Style.Theme.spacingMd
                            text: openRow.modelData[2]
                            variant: "caption"
                            color: Style.Theme.textSecondary
                        }

                        MouseArea {
                            id: openMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: view.ctl.doAction(openRow.modelData[0])
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                Common.CustomText {
                    Layout.fillWidth: true
                    Layout.leftMargin: Style.Theme.spacingMd
                    text: view.ctl.stagedCount + " of " + view.ctl.files.length + " staged" + (view.ctl.unpushed.length > 0 ? "\n" + view.ctl.unpushed.length + " commit(s) not pushed" : "")
                    variant: "caption"
                    color: Style.Theme.textSecondary
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: view.ctl.sections.indexOf(view.ctl.section)

                ChangesSection {
                    id: changesSection

                    ctl: view.ctl
                    active: view.active && view.ctl.section === "changes"
                }

                CommitsSection {
                    id: commitsSection

                    ctl: view.ctl
                    active: view.active && view.ctl.section === "commits"
                }

                BranchesSection {
                    ctl: view.ctl
                    active: view.active && view.ctl.section === "branches"
                }

                StashSection {
                    id: stashSection

                    ctl: view.ctl
                    active: view.active && view.ctl.section === "stashes"
                }
            }
        }

        Common.KeyHints {
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            leftText: view.hintText()
            rightText: "1-4 Section  ·  ? All actions  ·  Esc " + (view.ctl.diffFocus ? "Back" : "Projects")
        }
    }

    CommitDialog {
        id: commitDialog

        anchors.fill: parent
        ctl: view.ctl
        visible: view.ctl.dialog === "commit"
    }

    NameDialog {
        id: nameDialog

        anchors.fill: parent
        ctl: view.ctl
        visible: view.ctl.dialog === "name"
    }

    AccountDialog {
        id: accountDialog

        anchors.fill: parent
        ctl: view.ctl
        visible: view.ctl.dialog === "account"
    }

    ActionMenu {
        id: actionMenu

        anchors.fill: parent
        ctl: view.ctl
        visible: view.ctl.dialog === "menu"
    }

    RepoForm {
        id: publishForm

        anchors.fill: parent
        ctl: view.ctl
        visible: view.ctl.dialog === "publish"
    }

    ConfirmDialog {
        id: confirmDialog

        anchors.fill: parent
        ctl: view.ctl
        visible: view.ctl.pending !== null
    }
}
