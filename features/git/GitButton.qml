/**
 * GitButton.qml
 * ------------------------------------------------------------
 * One button in the Projects window: a label and its key, e.g.
 * "Push ↑2   Alt+P". Used in the header and under the commit message.
 *
 * HOW TO MODIFY:
 * - LOOK: the colors below (primary = accent tint, else an outline).
 * - ADD A BUTTON: add a row to headerActions or messageActions in
 *   GitProjects.qml and handle its id in doAction().
 *
 * NOTE:
 * - dim makes it half transparent (used while git.py is busy).
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick

Rectangle {
    id: button

    property string label: ""
    property string keyText: ""
    property bool primary: false
    property bool dim: false
    property color labelColor: button.primary ? Style.Theme.accent : Style.Theme.textPrimary

    signal clicked()

    implicitWidth: buttonRow.implicitWidth + Style.Theme.spacingMd * 2
    implicitHeight: buttonRow.implicitHeight + Style.Theme.spacingSm * 2
    radius: Style.Theme.radiusSm
    opacity: button.dim ? 0.5 : 1
    color: button.primary ? Style.Theme.tint(Style.Theme.surface, Style.Theme.accent, buttonMouse.containsMouse ? 0.4 : 0.25) : buttonMouse.containsMouse ? Style.Theme.surfaceHover : "transparent"
    border.width: button.primary ? 0 : 1
    border.color: Style.Theme.border

    Row {
        id: buttonRow

        anchors.centerIn: parent
        spacing: Style.Theme.spacingSm

        Common.CustomText {
            text: button.label
            variant: "caption"
            color: button.labelColor
            wrapMode: Text.NoWrap
        }

        Common.CustomText {
            text: button.keyText
            variant: "caption"
            color: Style.Theme.textSecondary
            wrapMode: Text.NoWrap
            visible: button.keyText !== ""
        }

    }

    MouseArea {
        id: buttonMouse

        anchors.fill: parent
        hoverEnabled: true
        onClicked: button.clicked()
    }

}
