/**
 * clock/variants/Stacked.qml
 * ------------------------------------------------------------
 * Purpose: the hour above the minutes (edit mode › Variant › Stacked),
 * small enough for the bar's height. Good in narrow or vertical bars.
 *
 * HOW TO MODIFY:
 *   size: text size in px; the hour is bold.
 */
import "../../.."
import QtQuick

Column {
    id: root

    // The clock module (set by BarModule).
    property Item module: null
    readonly property int size: Math.max(8, Math.floor(BarStyle.moduleHeight / 2) - 2)
    readonly property color color: root.module && root.module.onColor ? BarColors.onAccent : BarColors.foreground

    spacing: -2

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.module ? Qt.formatDateTime(root.module.now, BarStyle.clock24 ? "HH" : "hh") : ""
        color: root.color
        font.family: BarStyle.font
        font.pixelSize: root.size
        font.bold: true
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.module ? Qt.formatDateTime(root.module.now, "mm") : ""
        color: root.color
        font.family: BarStyle.font
        font.pixelSize: root.size
    }

}
