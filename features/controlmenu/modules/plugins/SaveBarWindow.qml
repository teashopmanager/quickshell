/**
 * SaveBarWindow.qml
 * ------------------------------------------------------------
 * Asks for a name and saves the bar you have now as a preset (Style › Bar ›
 * Saved bars › Save current bar).
 *
 * HOW TO MODIFY:
 * - Presets end up in appearance.json under "barPresets".
 * - Pick and delete them in BarPresets.qml next to this file.
 *
 * NOTE:
 * - Opened by Plugins.qml through open().
 * - Left with an empty field goes back to the Control Menu.
 */

import "../../../../ui" as Common
import "../../../../appearance" as Style
import QtQuick
import QtQuick.Layouts
import Quickshell

Scope {
    id: root

    property string name: ""
    readonly property var presets: Style.Appearance.data?.barPresets ?? ({
    })
    readonly property bool exists: Object.prototype.hasOwnProperty.call(root.presets, root.name.trim())
    readonly property bool isOpen: popup.isOpen

    signal backRequested()

    function open() {
        root.name = "";
        nameField.clear();
        popup.open();
        nameField.focusInput();
    }

    function close() {
        popup.close();
    }

    // Saves the bar under the typed name.
    function save() {
        const name = root.name.trim();
        if (name === "")
            return ;

        const copy = JSON.parse(JSON.stringify(root.presets));
        copy[name] = JSON.parse(JSON.stringify(Style.Appearance.data?.bar ?? ({
        })));
        Style.Appearance.setValue("", "barPresets", copy);
        root.close();
        root.backRequested();
        Quickshell.execDetached(["notify-send", "-a", "Quickshell", "-h", "string:x-quickshell-glyph:\u{F0C4F}", "Bar saved", "\"" + name + "\" is in Style › Bar › Saved bars"]);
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
                text: "\u{F0C4F}  Save current bar"
                font.pixelSize: Style.Theme.fontLarge
                font.weight: Font.Bold
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: "Saves the style, position, compact mode and every module's place."
                color: Style.Theme.textSecondary
                wrapMode: Text.WordWrap
            }

            Common.SearchField {
                id: nameField

                Layout.fillWidth: true
                placeholder: "Name, e.g. Work or Minimal..."
                onTextEdited: root.name = nameField.text
                onAccepted: root.save()
                onCancelled: root.close()
                onKeyPressed: function(event) {
                    if (nameField.text === "" && event.key === Qt.Key_Left) {
                        root.close();
                        root.backRequested();
                        event.accepted = true;
                    }
                }
            }

            Common.KeyHints {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(implicitHeight, Style.Theme.fontMedium + Style.Theme.spacingMd)
                leftText: root.exists ? "Replaces the saved \"" + root.name.trim() + "\"" : "← Back"
                rightText: "Enter Save  ·  Esc Close"
            }

        }

    }

}
