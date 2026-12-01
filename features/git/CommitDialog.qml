/**
 * CommitDialog.qml
 * ------------------------------------------------------------
 * The commit box (c): the message, Push after commit and Add to last
 * commit. Replaces the old Commit / Commit and push / Add to last buttons.
 *
 * HOW TO MODIFY:
 * - TEXTS: subtitle() and the CustomText items.
 * - DEFAULTS: ctl.openCommit() (push is off every time).
 *
 * NOTE:
 * - Keys: Enter commit, Ctrl+P push after commit, Ctrl+E add to last
 *   commit, Esc cancel.
 * - Add to last commit only shows while the last commit isn't pushed;
 *   with it, an empty message keeps the old message.
 * - The message is kept if the commit fails (ctl.commitDraft).
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: dialog

    property var ctl
    property string error: ""

    function start() {
        dialog.error = "";
        input.text = dialog.ctl.commitDraft;
        input.selectAll();
        input.forceActiveFocus();
    }

    function submit() {
        dialog.error = dialog.ctl.commitNow(input.text);
    }

    function subtitle() {
        const c = dialog.ctl;
        if (!c.repo)
            return "";

        const where = c.repo.name + " · " + c.repo.branch;
        if (c.commitAmend)
            return "Adds " + (c.stagedCount > 0 ? "the " + c.stagedCount + " staged file(s)" : "all changes") + " to the last commit · " + where;

        if (c.stagedCount > 0)
            return c.stagedCount + " staged file(s) · " + where;

        return "All " + c.files.length + " changed file(s) · " + where;
    }

    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.85)

    MouseArea {
        anchors.fill: parent
        onClicked: dialog.ctl.dialog = ""
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 620)
        height: column.implicitHeight + Style.Theme.spacingLg * 2
        radius: Style.Theme.radiusMd
        color: Style.Theme.surface
        border.width: 1
        border.color: Style.Theme.border

        // Clicks inside the box don't close it.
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
                    text: dialog.ctl.commitAmend ? "Add to last commit" : "Commit"
                    font.pixelSize: Style.Theme.fontLarge
                    font.bold: true
                }

                Common.CustomText {
                    Layout.fillWidth: true
                    text: dialog.subtitle()
                    variant: "caption"
                    color: Style.Theme.textSecondary
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: input.implicitHeight + Style.Theme.spacingMd * 2
                radius: Style.Theme.radiusSm
                color: Style.Theme.background
                border.width: 1
                border.color: dialog.error !== "" ? Style.Theme.error : input.activeFocus ? Style.Theme.accent : Style.Theme.border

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
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                            dialog.submit();
                        else if (event.key === Qt.Key_Escape)
                            dialog.ctl.dialog = "";
                        else if (ctrl && event.key === Qt.Key_P)
                            dialog.ctl.commitPush = !dialog.ctl.commitPush;
                        else if (ctrl && event.key === Qt.Key_E && dialog.ctl.canChangeLast)
                            dialog.ctl.commitAmend = !dialog.ctl.commitAmend;
                        else
                            return;
                        event.accepted = true;
                    }

                    Common.CustomText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: dialog.ctl.commitAmend ? "New message (empty keeps the old one)" : "What did you change?"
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

            // Options: [label, key, checked, toggle, visible]
            Repeater {
                model: [["Push after commit", "Ctrl+P", dialog.ctl.commitPush, "push", dialog.ctl.repo !== null && dialog.ctl.repo.remote !== ""], ["Add to last commit (not pushed yet)", "Ctrl+E", dialog.ctl.commitAmend, "amend", dialog.ctl.canChangeLast]]

                delegate: Rectangle {
                    id: option

                    required property var modelData

                    Layout.fillWidth: true
                    implicitHeight: optionRow.implicitHeight + Style.Theme.spacingSm * 2
                    radius: Style.Theme.radiusSm
                    color: optionMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
                    visible: option.modelData[4]

                    RowLayout {
                        id: optionRow

                        anchors.fill: parent
                        anchors.leftMargin: Style.Theme.spacingSm
                        anchors.rightMargin: Style.Theme.spacingSm
                        spacing: Style.Theme.spacingSm

                        Rectangle {
                            implicitWidth: 16
                            implicitHeight: 16
                            radius: 4
                            color: option.modelData[2] ? Style.Theme.accent : "transparent"
                            border.width: 1
                            border.color: option.modelData[2] ? Style.Theme.accent : Style.Theme.textSecondary

                            Common.CustomText {
                                anchors.centerIn: parent
                                text: "✓"
                                variant: "caption"
                                color: Style.Theme.background
                                visible: option.modelData[2]
                            }
                        }

                        Common.CustomText {
                            Layout.fillWidth: true
                            text: option.modelData[0]
                        }

                        Common.CustomText {
                            text: option.modelData[1]
                            variant: "caption"
                            color: Style.Theme.textSecondary
                        }
                    }

                    MouseArea {
                        id: optionMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (option.modelData[3] === "push")
                                dialog.ctl.commitPush = !dialog.ctl.commitPush;
                            else
                                dialog.ctl.commitAmend = !dialog.ctl.commitAmend;
                            input.forceActiveFocus();
                        }
                    }
                }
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
                    label: dialog.ctl.commitAmend ? (dialog.ctl.commitPush ? "Change and push" : "Change last commit") : (dialog.ctl.commitPush ? "Commit and push" : "Commit")
                    keyText: "Enter"
                    primary: true
                    onClicked: dialog.submit()
                }
            }
        }
    }
}
