/**
 * CommitsSection.qml
 * ------------------------------------------------------------
 * Section 2: the commits (not pushed first, then the ones on GitHub) and
 * what the selected commit changed.
 *
 * HOW TO MODIFY:
 * - WIDTH OF THE LIST: listShare.
 * - HOW MANY COMMITS: "-30" in git.py cmd_show.
 *
 * NOTE:
 * - ↑ commits are only on this computer. Push up to here (Enter, or the
 *   button on the row) sends that commit and the ones below it.
 * - Add to last / Undo last only show while the last commit isn't pushed.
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
            model: page.active ? page.ctl.commitRows : []
            currentIndex: page.ctl.commitIndex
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
                id: commitRow

                required property var modelData
                required property int index
                readonly property bool current: index === page.ctl.commitIndex
                // A header above the first unpushed and the first pushed commit.
                readonly property bool firstOfGroup: index === 0 || page.ctl.commitRows[index - 1].pushed !== modelData.pushed

                width: list.width

                Common.CustomText {
                    width: parent.width
                    visible: commitRow.firstOfGroup
                    topPadding: Style.Theme.spacingMd
                    bottomPadding: Style.Theme.spacingSm
                    leftPadding: Style.Theme.spacingSm
                    text: commitRow.modelData.pushed ? "On GitHub" : "Not pushed yet  ·  " + page.ctl.unpushed.length + "  ·  only on this computer"
                    variant: "caption"
                    color: commitRow.modelData.pushed ? Style.Theme.textSecondary : Style.Theme.warning
                }

                Rectangle {
                    width: parent.width
                    implicitHeight: commitLine.implicitHeight + Style.Theme.spacingSm * 2
                    radius: Style.Theme.radiusSm
                    color: commitRow.current ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, page.ctl.diffFocus ? 0.1 : 0.22) : commitMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                    MouseArea {
                        id: commitMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            page.ctl.commitIndex = commitRow.index;
                            page.ctl.diffFocus = false;
                        }
                    }

                    RowLayout {
                        id: commitLine

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Style.Theme.spacingSm
                        anchors.rightMargin: Style.Theme.spacingSm
                        spacing: Style.Theme.spacingSm

                        Common.CustomText {
                            text: commitRow.modelData.pushed ? " " : "↑"
                            color: Style.Theme.warning
                        }

                        Common.CustomText {
                            text: commitRow.modelData.hash
                            color: Style.Theme.textSecondary
                        }

                        Common.CustomText {
                            Layout.fillWidth: true
                            text: commitRow.modelData.subject
                            wrapMode: Text.NoWrap
                            elide: Text.ElideRight
                        }

                        Common.CustomText {
                            text: commitRow.modelData.when
                            variant: "caption"
                            color: Style.Theme.textSecondary
                            wrapMode: Text.NoWrap
                            visible: !pushHere.visible
                        }

                        GitButton {
                            id: pushHere

                            label: "Push up to here"
                            keyText: commitRow.current ? "Enter" : ""
                            visible: !commitRow.modelData.pushed && (commitRow.current || commitMouse.containsMouse)
                            onClicked: page.ctl.pushTo(commitRow.modelData)
                        }
                    }
                }
            }

            Common.CustomText {
                anchors.centerIn: parent
                text: "No commits yet"
                color: Style.Theme.textSecondary
                visible: list.count === 0
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Style.Theme.spacingSm
            visible: page.ctl.canChangeLast

            GitButton {
                Layout.fillWidth: true
                label: "Add to last commit"
                keyText: "e"
                onClicked: page.ctl.openCommit(true)
            }

            GitButton {
                Layout.fillWidth: true
                label: "Undo last commit"
                keyText: "x"
                onClicked: page.ctl.undoCommit()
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
        empty: "No commits yet"
    }
}
