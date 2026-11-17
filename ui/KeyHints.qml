/**
 * KeyHints.qml
 * ------------------------------------------------------------
 * Displays keyboard shortcut hints at the bottom of popups. Shows one hint
 * group on the left and one on the right.
 *
 * HOW TO MODIFY:
 * - Set leftText and rightText to change the hints.
 * - Change the CustomText variant to adjust typography.
 * - To extend it:
 *     2. Add more CustomText elements if more groups are needed.
 *
 * NOTE:
 * - Both texts stay on one line and are elided when too long.
 * - The right text may use at most 85% of the available width.
 */

import "../appearance" as Style
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root

    // Hint shown on the left, e.g. "↑ ↓ Navigate".
    property string leftText: ""
    // Hint shown on the right, e.g. "Enter Open  ·  Esc Close".
    property string rightText: ""

    spacing: Style.Theme.spacingSm

    CustomText {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: root.leftText
        variant: "caption"
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

    CustomText {
        Layout.minimumWidth: 0
        Layout.preferredWidth: implicitWidth
        text: root.rightText
        variant: "caption"
        horizontalAlignment: Text.AlignRight
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

}
