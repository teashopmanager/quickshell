/**
 * StashSection.qml
 * ------------------------------------------------------------
 * Section 4: the stashes (changes put away) and what the selected one
 * holds. Pop brings it back and removes it; Apply keeps a copy.
 *
 * HOW TO MODIFY:
 * - WIDTH OF THE LIST: listShare.
 *
 * NOTE:
 * - Stash (s) asks for an optional name; new files are stashed too.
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
        spacing: Style.Theme.spacingMd

        GitButton {
            Layout.fillWidth: true
            label: "Stash the changes"
            keyText: "s"
            primary: page.ctl.files.length > 0
            dim: page.ctl.files.length === 0
            onClicked: page.ctl.askName("stash")
        }

        ListView {
            id: list

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            model: page.active ? page.ctl.stashes : []
            currentIndex: page.ctl.stashIndex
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

            delegate: Rectangle {
                id: stashRow

                required property var modelData
                required property int index
                readonly property bool current: index === page.ctl.stashIndex

                width: list.width
                implicitHeight: stashColumn.implicitHeight + Style.Theme.spacingSm * 2
                radius: Style.Theme.radiusSm
                color: stashRow.current ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, page.ctl.diffFocus ? 0.1 : 0.22) : stashMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                MouseArea {
                    id: stashMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        page.ctl.stashIndex = stashRow.index;
                        page.ctl.diffFocus = false;
                    }
                }

                ColumnLayout {
                    id: stashColumn

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: Style.Theme.spacingMd
                    anchors.rightMargin: Style.Theme.spacingMd
                    spacing: 2

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: stashRow.modelData.message
                        wrapMode: Text.NoWrap
                        elide: Text.ElideRight
                    }

                    Common.CustomText {
                        Layout.fillWidth: true
                        text: stashRow.modelData.ref + "  ·  on " + stashRow.modelData.branch + "  ·  " + stashRow.modelData.when
                        variant: "caption"
                        color: Style.Theme.textSecondary
                        wrapMode: Text.NoWrap
                        elide: Text.ElideRight
                    }

                    Row {
                        spacing: Style.Theme.spacingSm
                        visible: stashRow.current

                        GitButton {
                            label: "Pop"
                            keyText: "Enter"
                            onClicked: page.ctl.stashAction("pop")
                        }

                        GitButton {
                            label: "Apply"
                            keyText: "a"
                            onClicked: page.ctl.stashAction("apply")
                        }

                        GitButton {
                            label: "Delete"
                            keyText: "d"
                            labelColor: Style.Theme.error
                            onClicked: page.ctl.stashAction("drop")
                        }
                    }
                }
            }

            Common.CustomText {
                anchors.centerIn: parent
                width: parent.width * 0.8
                horizontalAlignment: Text.AlignHCenter
                text: "No stashes.\ns puts your changes away so you can switch branch or pull."
                color: Style.Theme.textSecondary
                visible: list.count === 0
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
        empty: "No stash selected"
    }
}
