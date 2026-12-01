/**
 * ConfirmDialog.qml
 * ------------------------------------------------------------
 * "Are you sure?" before an action that can't be undone (discard, delete,
 * merge, abort merge). The question is ctl.pending.
 *
 * HOW TO MODIFY:
 * - LOOK: the box below (red border = careful).
 *
 * NOTE:
 * - Keys: Enter or y yes, Esc or n no. A click outside is no.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: dialog

    property var ctl

    color: Qt.rgba(Style.Theme.background.r, Style.Theme.background.g, Style.Theme.background.b, 0.85)
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Y)
            dialog.ctl.answer(true);
        else if (event.key === Qt.Key_Escape || event.key === Qt.Key_N)
            dialog.ctl.answer(false);
        else
            return;
        event.accepted = true;
    }

    MouseArea {
        anchors.fill: parent
        onClicked: dialog.ctl.answer(false)
    }

    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width * 0.9, 520)
        height: column.implicitHeight + Style.Theme.spacingLg * 2
        radius: Style.Theme.radiusMd
        color: Style.Theme.surface
        border.width: 1
        border.color: Style.Theme.error

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column

            anchors.fill: parent
            anchors.margins: Style.Theme.spacingLg
            spacing: Style.Theme.spacingLg

            Common.CustomText {
                Layout.fillWidth: true
                text: dialog.ctl.pending ? dialog.ctl.pending.text : ""
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Item {
                    Layout.fillWidth: true
                }

                GitButton {
                    label: "No"
                    keyText: "Esc"
                    onClicked: dialog.ctl.answer(false)
                }

                GitButton {
                    label: "Yes"
                    keyText: "Enter"
                    labelColor: Style.Theme.error
                    onClicked: dialog.ctl.answer(true)
                }
            }
        }
    }
}
