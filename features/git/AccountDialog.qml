/**
 * AccountDialog.qml
 * ------------------------------------------------------------
 * Switch account (i): which GitHub account pushes and pulls this repo.
 * Lists the Host aliases for github.com in ~/.ssh/config.
 *
 * HOW TO MODIFY:
 * - TEXTS: the CustomText items; the help at the bottom.
 * - ADD AN ACCOUNT: not here - a Host block in ~/.ssh/config (see help).
 *
 * NOTE:
 * - Keys: ↑ ↓ pick, Enter use for this repo, t test (ssh -T shows the
 *   GitHub user), Esc cancel.
 * - git.py checks that the account can reach the repo before it changes
 *   anything; if not, the repo keeps its account and the reason shows.
 * - The user names come from a test (t), cached in state/git.json.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: dialog

    property var ctl
    readonly property string current: dialog.ctl.repo && dialog.ctl.repo.account ? dialog.ctl.repo.account.alias : ""

    function start() {
        list.forceActiveFocus();
    }

    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.85)

    MouseArea {
        anchors.fill: parent
        onClicked: dialog.ctl.dialog = ""
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 640)
        height: column.implicitHeight + Style.Theme.spacingLg * 2
        radius: Style.Theme.radiusMd
        color: Style.Theme.surface
        border.width: 1
        border.color: Style.Theme.border

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column

            anchors.fill: parent
            anchors.margins: Style.Theme.spacingLg
            spacing: Style.Theme.spacingMd

            ColumnLayout {
                spacing: 2

                Common.CustomText {
                    text: "Account for " + (dialog.ctl.repo ? dialog.ctl.repo.name : "")
                    font.pixelSize: Style.Theme.fontLarge
                    font.bold: true
                }

                Common.CustomText {
                    Layout.fillWidth: true
                    text: (dialog.ctl.repo ? dialog.ctl.repo.github : "") + "  ·  now: " + dialog.ctl.accountText(dialog.ctl.repo)
                    variant: "caption"
                    color: dialog.ctl.accountColor(dialog.ctl.repo)
                }
            }

            ListView {
                id: list

                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(contentHeight, 320)
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                model: dialog.visible ? dialog.ctl.accounts : []
                currentIndex: dialog.ctl.accountIndex
                highlightMoveDuration: 0
                Keys.onPressed: event => {
                    const rows = dialog.ctl.accounts;
                    const row = rows[dialog.ctl.accountIndex];
                    if (event.key === Qt.Key_Down || event.text === "j")
                        dialog.ctl.accountIndex = Math.min(dialog.ctl.accountIndex + 1, rows.length - 1);
                    else if (event.key === Qt.Key_Up || event.text === "k")
                        dialog.ctl.accountIndex = Math.max(dialog.ctl.accountIndex - 1, 0);
                    else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && row)
                        dialog.ctl.setAccount(row.alias);
                    else if (event.text === "t" && row)
                        dialog.ctl.testAccount(row.alias);
                    else if (event.key === Qt.Key_Escape)
                        dialog.ctl.dialog = "";
                    else
                        return;
                    event.accepted = true;
                }

                delegate: Rectangle {
                    id: account

                    required property var modelData
                    required property int index
                    readonly property bool selected: index === dialog.ctl.accountIndex
                    readonly property bool inUse: modelData.alias === dialog.current

                    width: list.width
                    implicitHeight: accountRow.implicitHeight + Style.Theme.spacingSm * 2
                    radius: Style.Theme.radiusSm
                    color: account.selected ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, 0.22) : accountMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"

                    MouseArea {
                        id: accountMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (account.selected)
                                dialog.ctl.setAccount(account.modelData.alias);
                            else
                                dialog.ctl.accountIndex = account.index;
                            list.forceActiveFocus();
                        }
                    }

                    RowLayout {
                        id: accountRow

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Style.Theme.spacingMd
                        anchors.rightMargin: Style.Theme.spacingMd
                        spacing: Style.Theme.spacingMd

                        Common.CustomText {
                            Layout.preferredWidth: 14
                            text: account.inUse ? "✓" : ""
                            color: Style.Theme.success
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: account.modelData.login !== "" ? account.modelData.login : "unknown user"
                                font.bold: account.modelData.login !== ""
                                color: account.modelData.login !== "" ? Style.Theme.textPrimary : Style.Theme.textSecondary
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                            }

                            Common.CustomText {
                                Layout.fillWidth: true
                                text: account.modelData.alias + "  ·  " + account.modelData.identity
                                variant: "caption"
                                color: Style.Theme.textSecondary
                                wrapMode: Text.NoWrap
                                elide: Text.ElideMiddle
                            }
                        }

                        GitButton {
                            label: "Test"
                            keyText: account.selected ? "t" : ""
                            visible: account.selected || accountMouse.containsMouse
                            onClicked: dialog.ctl.testAccount(account.modelData.alias)
                        }

                        GitButton {
                            label: account.inUse ? "In use" : "Use"
                            keyText: account.selected && !account.inUse ? "Enter" : ""
                            primary: !account.inUse
                            visible: account.selected || accountMouse.containsMouse
                            onClicked: dialog.ctl.setAccount(account.modelData.alias)
                        }
                    }
                }
            }

            // How to add an account (an ssh Host block per GitHub account).
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: help.implicitHeight + Style.Theme.spacingMd * 2
                radius: Style.Theme.radiusSm
                color: Style.Theme.background

                Common.CustomText {
                    id: help

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingMd
                    text: "New account: a key (ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_<name>), its .pub on that GitHub account, and in ~/.ssh/config:\n  Host github-<name>\n      HostName github.com\n      IdentityFile ~/.ssh/id_ed25519_<name>\n      IdentitiesOnly yes"
                    variant: "caption"
                    color: Style.Theme.textSecondary
                    textFormat: Text.PlainText
                }
            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                leftText: "↑ ↓ Pick  ·  Enter Use for this repo  ·  t Test"
                rightText: "Esc Cancel"
            }
        }
    }
}
