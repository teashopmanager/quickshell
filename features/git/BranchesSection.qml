/**
 * BranchesSection.qml
 * ------------------------------------------------------------
 * Section 3: every branch (local, then the ones only on GitHub). The
 * selected row gets Switch / Merge into current / Delete buttons.
 *
 * HOW TO MODIFY:
 * - ROW BUTTONS: the Row at the end of the delegate.
 *
 * NOTE:
 * - Switching to a GitHub branch makes a local one that tracks it.
 * - Delete refuses a branch that isn't merged; D deletes it anyway.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: page

    property var ctl
    property bool active: true

    spacing: Style.Theme.spacingMd

    RowLayout {
        Layout.fillWidth: true

        Common.CustomText {
            Layout.fillWidth: true
            text: "You're on " + (page.ctl.repo ? page.ctl.repo.branch : "")
            color: Style.Theme.textSecondary
        }

        GitButton {
            label: "\u{F0415}  New branch"
            keyText: "n"
            primary: true
            onClicked: page.ctl.askName("branch")
        }
    }

    ListView {
        id: list

        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        model: page.active ? page.ctl.branchRows : []
        currentIndex: page.ctl.branchIndex
        highlightMoveDuration: 0
        onCurrentIndexChanged: list.positionViewAtIndex(list.currentIndex, ListView.Contain)
        delegate: Column {
            id: branchRow

            required property var modelData
            required property int index
            readonly property bool current: index === page.ctl.branchIndex
            readonly property bool here: page.ctl.repo !== null && branchRow.modelData.name === page.ctl.repo.branch
            // A header above the local and the GitHub-only branches.
            readonly property bool firstOfGroup: index === 0 || page.ctl.branchRows[index - 1].kind !== modelData.kind

            width: list.width

            Common.CustomText {
                width: parent.width
                visible: branchRow.firstOfGroup
                topPadding: Style.Theme.spacingMd
                bottomPadding: Style.Theme.spacingSm
                leftPadding: Style.Theme.spacingSm
                text: branchRow.modelData.kind === "local" ? "On this computer" : "Only on GitHub"
                variant: "caption"
                color: Style.Theme.textSecondary
            }

            Rectangle {
                width: parent.width
                implicitHeight: Math.max(branchText.implicitHeight, 30) + Style.Theme.spacingSm * 2
                radius: Style.Theme.radiusSm
                color: branchRow.current ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.22) : branchMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                MouseArea {
                    id: branchMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: page.ctl.branchIndex = branchRow.index
                    onDoubleClicked: page.ctl.switchBranch(branchRow.modelData)
                }

                Common.CustomText {
                    id: branchText

                    anchors.left: parent.left
                    anchors.right: buttons.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Style.Theme.spacingMd
                    text: (branchRow.modelData.kind === "remote" ? "\u{F0163}  " : "\u{E725}  ") + branchRow.modelData.name + (branchRow.here ? "   (current)" : "")
                    font.bold: branchRow.here
                    color: branchRow.here ? Style.Theme.accent : Style.Theme.textPrimary
                    wrapMode: Text.NoWrap
                    elide: Text.ElideRight
                }

                Row {
                    id: buttons

                    anchors.right: parent.right
                    anchors.rightMargin: Style.Theme.spacingSm
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.Theme.spacingSm
                    visible: !branchRow.here && (branchRow.current || branchMouse.containsMouse)

                    GitButton {
                        label: "Switch"
                        keyText: "Enter"
                        onClicked: page.ctl.switchBranch(branchRow.modelData)
                    }

                    GitButton {
                        label: "Merge into " + (page.ctl.repo ? page.ctl.repo.branch : "")
                        keyText: "m"
                        onClicked: page.ctl.mergeBranch(branchRow.modelData)
                    }

                    GitButton {
                        visible: branchRow.modelData.kind === "local"
                        label: "Delete"
                        keyText: "d"
                        labelColor: Style.Theme.error
                        onClicked: page.ctl.deleteBranch(branchRow.modelData, false)
                    }
                }
            }
        }
    }
}
