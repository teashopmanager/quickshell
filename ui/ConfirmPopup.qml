/**
 * ConfirmPopup.qml
 * ------------------------------------------------------------
 * Purpose: "Are you sure?" before something that can't be undone. A small
 * centered window with a question and two buttons.
 *     Common.ConfirmPopup { id: confirm }
 *     confirm.ask("Delete saved bar", "Are you sure you want to delete the bar \"Minimalist\"?",
 *                 "Delete", () => remove("Minimalist"))
 *
 * HOW TO MODIFY:
 * - LOOK: the box below; the red icon and line mark it as careful
 *   (danger: false makes it a plain question).
 * - SIZE: contentWidth.
 *
 * NOTE:
 * - Keys: Enter or Y yes, Esc or N no. "No" is also what closing does.
 * - answered(yes) is sent after either answer; the yes-callback runs first.
 * - Same keys and look as features/git/ConfirmDialog.qml (which belongs
 *   to the Git window); new code should use this one.
 */

import "../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    property string title: ""
    property string message: ""
    property string confirmText: "Yes"
    property string cancelText: "Cancel"
    // Red line and red confirm text, for deleting and the like.
    property bool danger: true
    // Run on yes (set by ask()).
    property var onYes: null
    readonly property bool isOpen: popup.isOpen

    // Sent after the answer: true = yes.
    signal answered(bool yes)

    // Asks; onYes runs when the answer is yes.
    function ask(title, message, confirmText, onYes) {
        root.title = title;
        root.message = message;
        root.confirmText = confirmText || "Yes";
        root.onYes = onYes || null;
        popup.open();
        Qt.callLater(() => {
            return keys.forceActiveFocus();
        });
    }

    function answer(yes) {
        if (!popup.isOpen)
            return ;

        const done = root.onYes;
        root.onYes = null;
        popup.close();
        if (yes && done)
            done();

        root.answered(yes);
    }

    CenteredPopup {
        id: popup

        contentWidth: 420
        contentHeight: column.implicitHeight
        onOpened: keys.forceActiveFocus()

        // Takes the keys (Enter / Y yes, Esc / N no).
        Item {
            id: keys

            anchors.fill: parent
            focus: true
            Keys.onPressed: (event) => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Y)
                    root.answer(true);
                else if (event.key === Qt.Key_Escape || event.key === Qt.Key_N)
                    root.answer(false);
                else
                    return ;
                event.accepted = true;
            }
        }

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Style.Theme.spacingMd

            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                CustomText {
                    text: root.danger ? "\u{F0028}" : "\u{F02D7}"
                    color: root.danger ? Style.Theme.error : Style.Theme.accent
                    font.pixelSize: Style.Theme.fontLarge
                }

                CustomText {
                    Layout.fillWidth: true
                    text: root.title
                    font.pixelSize: Style.Theme.fontLarge
                    font.weight: Font.Bold
                }

            }

            // Red line under the title when it is careful.
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: root.danger ? Style.Theme.error : Style.Theme.border
                opacity: 0.6
            }

            CustomText {
                Layout.fillWidth: true
                text: root.message
                wrapMode: Text.WordWrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Style.Theme.spacingSm

                Item {
                    Layout.fillWidth: true
                }

                CustomButton {
                    implicitWidth: 110
                    implicitHeight: 36
                    outlined: true
                    text: root.cancelText
                    onClicked: root.answer(false)
                }

                // Red edge when it is careful.
                CustomButton {
                    implicitWidth: 110
                    implicitHeight: 36
                    outlined: true
                    border.color: root.danger ? Style.Theme.error : Style.Theme.accent
                    text: root.confirmText
                    onClicked: root.answer(true)
                }

            }

            CustomText {
                Layout.alignment: Qt.AlignRight
                text: "Esc " + root.cancelText.toLowerCase() + "  ·  Enter " + root.confirmText.toLowerCase()
                color: Style.Theme.textSecondary
                font.pixelSize: Style.Theme.fontSmall
            }

        }

    }

}
