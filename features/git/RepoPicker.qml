/**
 * RepoPicker.qml
 * ------------------------------------------------------------
 * The small Projects window (Super+G): every repo, with its branch and a
 * short status. Enter opens the repo in the big window (RepoView).
 *
 * HOW TO MODIFY:
 * - ROW LOOK: the delegate below (name, status, branch · path).
 * - KEYS: handleKey().
 *
 * NOTE:
 * - Keys: type to search, ↑ ↓ pick, Enter open, Alt+N new repo,
 *   Alt+R refresh (fetch), Esc clear the search / close.
 * - Status: ●3 changed files, ↑ to push, ↓ to pull, ✓ clean,
 *   "local" not on GitHub.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Item {
    id: picker

    property var ctl

    function restoreFocus() {
        if (picker.ctl.dialog === "new")
            form.start("new", "~/Projects/", "");
        else
            keys.forceActiveFocus();
    }

    function handleKey(event) {
        const alt = event.modifiers & Qt.AltModifier;
        const ctrl = event.modifiers & Qt.ControlModifier;
        const key = event.key;
        if (key === Qt.Key_Down || (ctrl && key === Qt.Key_N))
            picker.ctl.select(picker.ctl.selectedIndex + 1);
        else if (key === Qt.Key_Up || (ctrl && key === Qt.Key_P))
            picker.ctl.select(picker.ctl.selectedIndex - 1);
        else if ((key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Right) && picker.ctl.selected)
            picker.ctl.openRepo(picker.ctl.selected.id);
        else if (key === Qt.Key_Escape && picker.ctl.query !== "")
            picker.ctl.query = "";
        else if (key === Qt.Key_Escape)
            picker.ctl.close();
        else if (key === Qt.Key_Backspace && picker.ctl.query !== "")
            picker.ctl.query = picker.ctl.query.slice(0, -1);
        else if (alt && key === Qt.Key_N)
            picker.ctl.dialog = "new";
        else if (alt && key === Qt.Key_R)
            picker.ctl.refresh(true);
        else if (!alt && !ctrl && event.text.length === 1 && event.text >= " ")
            picker.ctl.query += event.text;
        else
            return;
        event.accepted = true;
    }

    ColumnLayout {
        id: keys

        anchors.fill: parent
        spacing: Style.Theme.spacingMd
        Keys.onPressed: event => {
            return picker.handleKey(event);
        }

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
                Layout.fillWidth: true
                text: picker.ctl.busy ? picker.ctl.busyText : ""
                variant: "caption"
                color: Style.Theme.accent
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
            }

            GitButton {
                label: "\u{F0415}  New repo"
                keyText: "Alt+N"
                onClicked: picker.ctl.dialog = "new"
            }
        }

        // Search: the window catches the typing, this only shows it.
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: searchText.implicitHeight + Style.Theme.spacingMd * 2
            radius: Style.Theme.radiusSm
            color: Style.Theme.surface
            border.width: 1
            border.color: picker.ctl.query !== "" ? Style.Theme.accent : Style.Theme.border

            Common.CustomText {
                id: searchText

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Style.Theme.spacingMd
                text: picker.ctl.query !== "" ? picker.ctl.query + "▏" : "\u{F0349}  Type to search"
                color: picker.ctl.query !== "" ? Style.Theme.textPrimary : Style.Theme.textSecondary
                wrapMode: Text.NoWrap
                elide: Text.ElideLeft
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: list

                anchors.fill: parent
                clip: true
                spacing: Style.Theme.spacingXs
                boundsBehavior: Flickable.StopAtBounds
                model: picker.ctl.filtered
                currentIndex: picker.ctl.selectedIndex
                highlightMoveDuration: 0
                onCurrentIndexChanged: list.positionViewAtIndex(list.currentIndex, ListView.Contain)

                delegate: Common.SelectableItem {
                    id: row

                    required property var modelData
                    required property int index

                    width: list.width
                    implicitHeight: rowColumn.implicitHeight + Style.Theme.spacingMd * 2
                    selected: index === picker.ctl.selectedIndex
                    onClicked: {
                        if (picker.ctl.selectedIndex === row.index)
                            picker.ctl.openRepo(row.modelData.id);
                        else
                            picker.ctl.select(row.index);
                        keys.forceActiveFocus();
                    }

                    ColumnLayout {
                        id: rowColumn

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Style.Theme.spacingLg
                        anchors.rightMargin: Style.Theme.spacingLg
                        spacing: 2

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
                                text: picker.ctl.badgeText(row.modelData)
                                color: picker.ctl.badgeColor(row.modelData)
                                wrapMode: Text.NoWrap
                            }
                        }

                        Common.CustomText {
                            Layout.fillWidth: true
                            text: "\u{E725} " + row.modelData.branch + "  ·  " + row.modelData.path + (picker.ctl.accountText(row.modelData) !== "" ? "  ·  " + picker.ctl.accountText(row.modelData) : "")
                            variant: "caption"
                            color: picker.ctl.accountColor(row.modelData)
                            wrapMode: Text.NoWrap
                            elide: Text.ElideMiddle
                        }
                    }
                }
            }

            Common.CustomText {
                anchors.centerIn: parent
                width: parent.width * 0.8
                horizontalAlignment: Text.AlignHCenter
                text: picker.ctl.projects.length === 0 ? "Looking for repos…" : picker.ctl.query !== "" ? "Nothing matches" : "No repos found in ~/Projects.\nAlt+N makes a new one."
                variant: "secondary"
                visible: picker.ctl.filtered.length === 0
            }
        }

        Common.KeyHints {
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            leftText: "↑ ↓ Pick  ·  Enter Open  ·  Type to search  ·  Alt+R Refresh"
            rightText: "Esc Close"
        }
    }

    RepoForm {
        id: form

        anchors.fill: parent
        ctl: picker.ctl
        visible: picker.ctl.dialog === "new"
    }
}
