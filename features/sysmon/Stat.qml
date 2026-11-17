/**
 * Stat.qml
 * ------------------------------------------------------------
 * A big number with a small label under it, e.g. "18%" / "usage",
 * used in the System monitor's Performance tab.
 *
 * HOW TO MODIFY:
 * - BIGGER NUMBERS: valueSize.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property string value: "–"
    property string label: ""
    property int valueSize: Math.round(Style.Theme.fontTitle * 1.4)

    spacing: 0

    Common.CustomText {
        text: root.value
        font.pixelSize: root.valueSize
        font.bold: true
        wrapMode: Text.NoWrap
    }

    Common.CustomText {
        text: root.label
        variant: "caption"
        color: Style.Theme.textSecondary
        wrapMode: Text.NoWrap
    }

}
