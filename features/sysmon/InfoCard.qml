/**
 * InfoCard.qml
 * ------------------------------------------------------------
 * A small card in the System monitor's Performance tab: a label, a big
 * value, and optionally a bar, a small graph and a few lines of detail.
 *
 * HOW TO MODIFY:
 * - TALLER GRAPH: graphHeight.
 *
 * NOTE:
 * - fraction below 0 hides the bar; an empty series hides the graph.
 * - lines is a list of strings shown under everything else.
 */

import "../../appearance" as Style
import "../../ui" as Common
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property string label: ""
    property string value: "–"
    property string sub: ""
    property real fraction: -1
    property color accentColor: Style.Theme.accent
    property var series: []
    property bool autoScale: true
    property int graphHeight: 34
    property var lines: []

    implicitHeight: column.implicitHeight + Style.Theme.spacingMd * 2
    radius: Style.Theme.radiusMd
    color: Style.Theme.surface

    ColumnLayout {
        id: column

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Style.Theme.spacingMd
        spacing: Style.Theme.spacingSm

        Common.CustomText {
            text: root.label
            variant: "caption"
            color: Style.Theme.textSecondary
            wrapMode: Text.NoWrap
        }

        Common.CustomText {
            Layout.fillWidth: true
            text: root.value
            font.pixelSize: Style.Theme.fontLarge
            font.bold: true
            wrapMode: Text.Wrap
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: Style.Theme.surfaceHover
            visible: root.fraction >= 0

            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.fraction))
                height: parent.height
                radius: 3
                color: root.accentColor
            }

        }

        Graph {
            Layout.fillWidth: true
            Layout.preferredHeight: root.graphHeight
            series: root.series
            autoScale: root.autoScale
            lineWidth: 1.5
            visible: root.series.length > 0
        }

        Common.CustomText {
            Layout.fillWidth: true
            text: root.sub
            variant: "caption"
            color: Style.Theme.textSecondary
            wrapMode: Text.Wrap
            visible: root.sub !== ""
        }

        Repeater {
            model: root.lines

            delegate: Common.CustomText {
                required property var modelData

                Layout.fillWidth: true
                text: modelData
                variant: "caption"
                wrapMode: Text.Wrap
            }

        }

    }

}
