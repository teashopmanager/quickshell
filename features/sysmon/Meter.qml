/**
 * Meter.qml
 * ------------------------------------------------------------
 * One line in the System monitor: a label, a bar and a value,
 * e.g. "VRAM   [=====      ]   1.1 / 4 GB".
 *
 * HOW TO MODIFY:
 * - WIDER LABEL OR VALUE: labelWidth, valueWidth.
 *
 * NOTE:
 * - fraction is 0..1; values outside are clamped.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root

    property string label: ""
    property string value: ""
    property real fraction: 0
    property color color: Style.Theme.accent
    property int labelWidth: 96
    property int valueWidth: 120

    spacing: Style.Theme.spacingMd

    Common.CustomText {
        Layout.preferredWidth: root.labelWidth
        text: root.label
        variant: "caption"
        color: Style.Theme.textSecondary
        wrapMode: Text.NoWrap
        elide: Text.ElideRight
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 8
        radius: 4
        color: Style.Theme.surfaceHover

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.fraction))
            height: parent.height
            radius: 4
            color: root.color

            Behavior on width {
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.OutCubic
                }

            }

        }

    }

    Common.CustomText {
        Layout.preferredWidth: root.valueWidth
        horizontalAlignment: Text.AlignRight
        text: root.value
        variant: "caption"
        wrapMode: Text.NoWrap
    }

}
