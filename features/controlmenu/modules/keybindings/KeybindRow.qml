/**
 * KeybindRow.qml
 * ------------------------------------------------------------
 * One row in the Keybindings window: shortcut and description.
 *
 * HOW TO MODIFY:
 * - Change shortcutWidth (set by KeybindsWindow) to resize
 *   the first column.
 * - Change the key cap Rectangle to restyle the keys.
 * - Change selection colors in ui/SelectableItem.qml.
 *
 * NOTE:
 * - The shortcut is split on " + " into separate key caps
 *   with a "+" between them.
 * - KeybindsWindow.qml owns the selection and keyboard navigation.
 */

import "../../../../appearance" as Style
import "../../../../ui" as Common
import QtQuick
import QtQuick.Layouts

Common.SelectableItem {
    id: root

    // Shortcut text, e.g. "SUPER + SHIFT + Q".
    property string shortcut: ""
    // Human-readable description of the bind.
    property string description: ""
    // Submap the bind belongs to, or "" for the global map.
    property string submap: ""
    // Search query used to highlight matching description text.
    property string searchQuery: ""
    // Width of the shortcut column.
    property int shortcutWidth: 300

    // Emitted when the row is clicked.
    signal activated()

    implicitHeight: Math.max(44, descriptionColumn.implicitHeight + Style.Theme.spacingSm * 2)
    onClicked: root.activated()

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Style.Theme.spacingMd
        anchors.rightMargin: Style.Theme.spacingMd
        spacing: Style.Theme.spacingLg

        // First column: one key cap per key.
        Item {
            Layout.preferredWidth: root.shortcutWidth
            Layout.fillHeight: true
            clip: true

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.Theme.spacingXs

                Repeater {
                    model: root.shortcut.split(" + ")

                    // A "+" before every key except the first, then the key cap.
                    delegate: Row {
                        required property string modelData
                        required property int index

                        spacing: Style.Theme.spacingXs

                        Common.CustomText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "+"
                            variant: "caption"
                            font.bold: true
                            wrapMode: Text.NoWrap
                            visible: index > 0
                        }

                        Rectangle {
                            implicitWidth: keyText.implicitWidth + Style.Theme.spacingSm * 2
                            implicitHeight: keyText.implicitHeight + Style.Theme.spacingXs * 2
                            radius: Style.Theme.radiusSm
                            color: Style.Theme.surface
                            border.width: 1
                            border.color: root.selected ? Style.Theme.accent : Style.Theme.border

                            Common.CustomText {
                                id: keyText

                                anchors.centerIn: parent
                                text: modelData
                                variant: "caption"
                                color: root.selected ? Style.Theme.accent : Style.Theme.textPrimary
                                font.bold: true
                                wrapMode: Text.NoWrap
                            }

                        }

                    }

                }

            }

        }

        // Second column: description and optional submap.
        ColumnLayout {
            id: descriptionColumn

            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            // Description as plain text, also while searching.
            Common.CustomText {
                Layout.fillWidth: true
                text: root.description
                textFormat: Text.PlainText
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
            }

            Common.CustomText {
                Layout.fillWidth: true
                text: root.submap + " submap"
                variant: "caption"
                wrapMode: Text.NoWrap
                visible: root.submap !== ""
            }

        }

    }

}
