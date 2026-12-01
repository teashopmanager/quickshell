/**
 * ChangesSection.qml
 * ------------------------------------------------------------
 * Section 1: the changed files (staged first, then the rest) with the
 * Commit, Stash and Discard buttons, and the diff of the selected file.
 *
 * HOW TO MODIFY:
 * - WIDTH OF THE FILE LIST: listShare.
 * - ROW LOOK: the file delegate (dot, status letter, path, +/-).
 *
 * NOTE:
 * - Dot: ● staged, ◐ partly staged, ○ not staged. Click the dot (or
 *   Space) to stage / unstage.
 * - Keys are handled in RepoView; clicks select and call ctl.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: page

    property var ctl
    property bool active: true
    property real listShare: 0.42
    property alias diffView: diff

    spacing: Style.Theme.spacingLg

    ColumnLayout {
        // Both columns fill; the widths split by listShare.
        Layout.fillWidth: true
        Layout.preferredWidth: Math.round(page.listShare * 1000)
        Layout.fillHeight: true
        spacing: Style.Theme.spacingSm

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: page.active ? page.ctl.files : []
            currentIndex: page.ctl.fileIndex
            highlightMoveDuration: 0
            onCurrentIndexChanged: list.positionViewAtIndex(list.currentIndex, ListView.Contain)

            // Accent border while the list has the keys (not the diff).
            // parent: list puts it on the list itself, not in the scrolling content.
            Rectangle {
                parent: list
                anchors.fill: list
                // On top of the rows, inside the edge (the list clips what's outside).
                z: 2
                radius: Style.Theme.radiusMd
                color: "transparent"
                border.width: page.active && !page.ctl.diffFocus ? 1 : 0
                border.color: Style.Theme.accent
            }
            delegate: Column {
                id: fileRow

                required property var modelData
                required property int index
                readonly property bool current: index === page.ctl.fileIndex
                // A header above the first file of each group.
                readonly property bool firstOfGroup: index === 0 || page.ctl.files[index - 1].group !== modelData.group

                width: list.width

                RowLayout {
                    width: parent.width
                    height: headerText.implicitHeight + Style.Theme.spacingMd * 2
                    visible: fileRow.firstOfGroup

                    Common.CustomText {
                        id: headerText

                        Layout.fillWidth: true
                        Layout.leftMargin: Style.Theme.spacingSm
                        text: (fileRow.modelData.group === "staged" ? "Staged" : "Not staged") + "  ·  " + page.ctl.files.filter(f => {
                            return f.group === fileRow.modelData.group;
                        }).length
                        variant: "caption"
                        color: Style.Theme.textSecondary
                    }

                    Common.CustomText {
                        Layout.rightMargin: Style.Theme.spacingSm
                        text: fileRow.modelData.group === "staged" ? "unstage all" : "stage all  a"
                        variant: "caption"
                        color: Style.Theme.accent
                        visible: fileRow.modelData.group === "unstaged" || page.ctl.allStaged

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: page.ctl.stageAll()
                        }
                    }
                }

                Rectangle {
                    width: parent.width
                    implicitHeight: fileLine.implicitHeight + Style.Theme.spacingSm * 2
                    radius: Style.Theme.radiusSm
                    color: fileRow.current ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, page.ctl.diffFocus ? 0.1 : 0.22) : fileMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                    MouseArea {
                        id: fileMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            page.ctl.fileIndex = fileRow.index;
                            page.ctl.diffFocus = false;
                        }
                    }

                    RowLayout {
                        id: fileLine

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Style.Theme.spacingSm
                        anchors.rightMargin: Style.Theme.spacingSm
                        spacing: Style.Theme.spacingSm

                        Common.CustomText {
                            Layout.preferredWidth: 16
                            text: fileRow.modelData.staged && fileRow.modelData.unstaged ? "◐" : fileRow.modelData.staged ? "●" : "○"
                            color: fileRow.modelData.staged ? Style.Theme.success : Style.Theme.textSecondary

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -6
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.ctl.toggleStage(fileRow.index)
                            }
                        }

                        Common.CustomText {
                            Layout.preferredWidth: 14
                            text: fileRow.modelData.status
                            font.bold: true
                            color: fileRow.modelData.status === "A" ? Style.Theme.success : fileRow.modelData.status === "D" || fileRow.modelData.status === "U" ? Style.Theme.error : Style.Theme.warning
                        }

                        Common.CustomText {
                            Layout.fillWidth: true
                            text: fileRow.modelData.path
                            wrapMode: Text.NoWrap
                            elide: Text.ElideMiddle
                        }

                        Common.CustomText {
                            text: (fileRow.modelData.added !== "" && fileRow.modelData.added !== "0" ? "+" + fileRow.modelData.added : "") + (fileRow.modelData.removed !== "" && fileRow.modelData.removed !== "0" ? "  −" + fileRow.modelData.removed : "")
                            variant: "caption"
                            color: Style.Theme.textSecondary
                            wrapMode: Text.NoWrap
                        }
                    }
                }
            }

            Common.CustomText {
                anchors.centerIn: parent
                text: "Nothing to commit"
                color: Style.Theme.textSecondary
                visible: list.count === 0
            }
        }

        GitButton {
            Layout.fillWidth: true
            implicitHeight: 40
            label: page.ctl.stagedCount > 0 ? "Commit " + page.ctl.stagedCount + " staged file" + (page.ctl.stagedCount === 1 ? "" : "s") : "Commit all changes"
            keyText: "c"
            primary: true
            dim: page.ctl.busy || page.ctl.files.length === 0
            onClicked: page.ctl.openCommit(false)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Style.Theme.spacingSm

            GitButton {
                Layout.fillWidth: true
                label: "Stash"
                keyText: "s"
                dim: page.ctl.files.length === 0
                onClicked: page.ctl.askName("stash")
            }

            GitButton {
                Layout.fillWidth: true
                label: "Discard file"
                keyText: "d"
                labelColor: Style.Theme.error
                dim: page.ctl.files.length === 0
                onClicked: page.ctl.discardFile()
            }

            GitButton {
                Layout.fillWidth: true
                label: "Discard all"
                keyText: "D"
                labelColor: Style.Theme.error
                dim: page.ctl.files.length === 0
                onClicked: page.ctl.discardAll()
            }
        }
    }

    DiffView {
        id: diff

        Layout.fillWidth: true
        Layout.preferredWidth: Math.round((1 - page.listShare) * 1000)
        Layout.fillHeight: true
        ctl: page.ctl
        active: page.active
        empty: "Nothing changed.\nCommits (2) shows what earlier commits changed."
    }
}
