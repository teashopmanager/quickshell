/**
 * clipboard/variants/Swatch.qml
 * ------------------------------------------------------------
 * Purpose: a dot in the copied color, shown when the clipboard holds a
 * color (#5DCAA5, rgb(...)). Also used by colorpicker.
 *
 * HOW TO MODIFY:
 *   size (px). The module needs a "swatch" (a color string) or "text".
 */
import "../../.."
import QtQuick

Rectangle {
    id: root

    // The module (set by BarModule); its swatch (or text) is the color.
    property Item module: null
    readonly property int size: 10

    width: size
    height: size
    radius: size / 2
    color: root.module ? ("swatch" in root.module ? root.module.swatch : root.module.text.trim()) : "transparent"
    border.width: 1
    border.color: BarColors.border
}
