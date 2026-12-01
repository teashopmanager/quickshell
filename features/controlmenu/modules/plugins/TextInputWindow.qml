/**
 * TextInputWindow.qml
 * ------------------------------------------------------------
 * Asks for one line of text: a new name for a world clock city, your own
 * ping host, a repo path, coordinates. Same look as Save current bar.
 *     input.ask("Rename NYC", "Short name shown in the bar", "NYC", (text) => ...)
 *
 * HOW TO MODIFY:
 * - The window's width: contentWidth below.
 *
 * NOTE:
 * - Enter calls the callback with the trimmed text (empty text is ignored).
 * - Left with an empty field, or Esc, goes back (backRequested) without
 *   calling it.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    property string title: ""
    property string hint: ""
    property string text: ""
    // Called with the text on Enter.
    property var callback: null
    readonly property bool isOpen: popup.isOpen

    signal backRequested()

    // Opens the window. initial is put in the field.
    function ask(title, hint, initial, callback) {
        root.title = title;
        root.hint = hint;
        root.callback = callback;
        root.text = initial || "";
        field.clear();
        popup.open();
        field.focusInput();
        // Start with the current value, ready to edit.
        if (root.text !== "")
            field.text = root.text;

    }

    function close() {
        popup.close();
    }

    function accept() {
        const value = root.text.trim();
        if (value === "")
            return ;

        const done = root.callback;
        root.close();
        if (done)
            done(value);

        root.backRequested();
    }

    Common.CenteredPopup {
        id: popup

        contentWidth: Math.round(Style.WindowSizes.keybindsWidth * 0.6)
        contentHeight: column.implicitHeight

        ColumnLayout {
            id: column

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Style.Theme.spacingMd

            Common.CustomText {
                Layout.fillWidth: true
                text: root.title
                font.pixelSize: Style.Theme.fontLarge
                font.weight: Font.Bold
            }

            Common.CustomText {
                Layout.fillWidth: true
                visible: root.hint !== ""
                text: root.hint
                color: Style.Theme.textSecondary
                wrapMode: Text.WordWrap
            }

            Common.SearchField {
                id: field

                Layout.fillWidth: true
                placeholder: root.text !== "" ? root.text : "Type here..."
                onTextEdited: root.text = field.text
                onAccepted: root.accept()
                onCancelled: {
                    root.close();
                    root.backRequested();
                }
                onKeyPressed: function(event) {
                    if (field.text === "" && event.key === Qt.Key_Left) {
                        root.close();
                        root.backRequested();
                        event.accepted = true;
                    }
                }
            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(implicitHeight, Style.Theme.fontMedium + Style.Theme.spacingMd)
                leftText: "← Back"
                rightText: "Enter Save  ·  Esc Close"
            }

        }

    }

}
