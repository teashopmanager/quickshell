/**
 * NameDialog.qml
 * ------------------------------------------------------------
 * A small box that asks for one name: a new branch (n) or a stash (s).
 *
 * HOW TO MODIFY:
 * - TEXTS: texts() (title, help, placeholder per kind).
 * - ANOTHER KIND: a case in texts() and in ctl.submitName().
 *
 * NOTE:
 * - Keys: Enter OK, Esc cancel. The stash name may be empty.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: dialog

    property var ctl
    property string error: ""
    readonly property var texts: dialog.ctl.nameKind === "branch" ? ["New branch", "From " + (dialog.ctl.repo ? dialog.ctl.repo.branch : "") + ", and switch to it. Your changes come along.", "feature-name", "Create and switch"] : ["Stash the changes", "Puts all " + dialog.ctl.files.length + " changed file(s) away (new files too). Stashes (4) brings them back.", "Name (optional)", "Stash"]

    function start() {
        dialog.error = "";
        input.text = "";
        input.forceActiveFocus();
    }

    function submit() {
        dialog.error = dialog.ctl.submitName(input.text);
    }

    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.85)

    MouseArea {
        anchors.fill: parent
        onClicked: dialog.ctl.dialog = ""
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 520)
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

            Common.CustomText {
                text: dialog.texts[0]
                font.pixelSize: Style.Theme.fontLarge
                font.bold: true
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: dialog.texts[1]
                variant: "caption"
                color: Style.Theme.textSecondary
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: input.implicitHeight + Style.Theme.spacingMd * 2
                radius: Style.Theme.radiusSm
                color: Style.Theme.background
                border.width: 1
                border.color: dialog.error !== "" ? Style.Theme.error : Style.Theme.accent

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.margins: Style.Theme.spacingMd
                    color: Style.Theme.textPrimary
                    selectionColor: Style.Theme.accent
                    font.family: Style.Theme.fontFamily
                    font.pixelSize: Style.Theme.fontMedium
                    clip: true
                    onTextEdited: dialog.error = ""
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                            dialog.submit();
                        else if (event.key === Qt.Key_Escape)
                            dialog.ctl.dialog = "";
                        else
                            return;
                        event.accepted = true;
                    }

                    Common.CustomText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: dialog.texts[2]
                        color: Style.Theme.textSecondary
                        visible: input.text === ""
                    }
                }
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: dialog.error
                variant: "caption"
                color: Style.Theme.error
                visible: dialog.error !== ""
            }

            RowLayout {
                Layout.fillWidth: true

                Common.CustomText {
                    Layout.fillWidth: true
                    text: "Esc Cancel"
                    variant: "caption"
                    color: Style.Theme.textSecondary
                }

                GitButton {
                    label: dialog.texts[3]
                    keyText: "Enter"
                    primary: true
                    onClicked: dialog.submit()
                }
            }
        }
    }
}
