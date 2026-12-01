/**
 * clock/variants/Binary.qml
 * ------------------------------------------------------------
 * Purpose: the time as binary dots (edit mode › Variant › Binary). Four
 * columns, one per digit (H H M M); each column is 8 4 2 1 from the top,
 * a lit dot adds its number. 20:07 -> 2, 0, 0, 7.
 *
 * HOW TO MODIFY:
 *   dot and spacing (px); the lit color is the module's color.
 */
import "../../.."
import QtQuick

Grid {
    id: root

    // The clock module (set by BarModule).
    property Item module: null
    readonly property string digits: root.module ? Qt.formatDateTime(root.module.now, BarStyle.clock24 ? "HHmm" : "hhmm") : "0000"
    readonly property int dot: Math.max(3, Math.floor((BarStyle.moduleHeight - 6) / 4) - 1)
    readonly property color lit: root.module && root.module.onColor ? BarColors.onAccent : root.module ? root.module.paint : BarColors.accent

    columns: 4
    spacing: 1

    Repeater {
        // Row by row: bit 8, 4, 2, 1; column by column: the four digits.
        model: 16

        delegate: Rectangle {
            required property int index
            readonly property int bit: [8, 4, 2, 1][Math.floor(index / 4)]
            readonly property int digit: parseInt(root.digits.charAt(index % 4)) || 0

            width: root.dot
            height: root.dot
            radius: 1
            color: (digit & bit) ? root.lit : BarColors.border
        }

    }

}
